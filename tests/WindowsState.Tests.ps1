BeforeAll {
    . "$PSScriptRoot/../scripts/lib/Common.ps1"
    . "$PSScriptRoot/../scripts/lib/WindowsState.ps1"

    function Get-PnpDevice {
        param([string[]]$Class, [switch]$PresentOnly)
    }
    function Get-MpComputerStatus { }
    function Get-BitLockerVolume { }
    function powercfg {
        $first = $args[0]
        if ($first -eq '/getactivescheme') { return $script:PcfgActive }
        if ($first -eq '/list') { return $script:PcfgList }
        return ''
    }
}

Describe 'Windows state audit' {
    BeforeEach {
        $script:Cim = @{}
        $script:CimFail = @()
        $script:Pnp = @()
        $script:PnpFail = $false
        $script:PcfgActive = ''
        $script:PcfgList = ''
        $script:ItemProps = @{}
        $script:ItemFail = @()

        Mock Get-CimInstance {
            param($ClassName, $Namespace)
            if ($script:CimFail -contains $ClassName) { throw "Acceso denegado: $ClassName" }
            $script:Cim[$ClassName]
        }
        Mock Get-PnpDevice {
            if ($script:PnpFail) { throw 'Get-PnpDevice no disponible' }
            $script:Pnp
        }
        Mock Get-ItemProperty {
            param($LiteralPath, $ErrorAction)
            $path = [string]$LiteralPath
            foreach ($pat in $script:ItemFail) {
                if ($path -like $pat) { throw 'Acceso denegado al registro' }
            }
            if ($script:ItemProps.ContainsKey($path)) { return $script:ItemProps[$path] }
            return $null
        }
    }

    Context 'Startup' {
        It 'StartupApproved first byte 2 means enabled' {
            $script:Cim['Win32_StartupCommand'] = [pscustomobject]@{
                Name     = 'Discord'
                Command  = 'C:\Discord\Discord.exe'
                Location = 'HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Run'
                User     = 'testuser'
            }
            $script:ItemProps['HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'] =
                [pscustomobject]@{ Discord = [byte[]](2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0) }
            $rows = Get-PcokStartup
            $rows.Count | Should -Be 1
            $rows[0].name | Should -Be 'Discord'
            $rows[0].state | Should -Be 'enabled'
        }

        It 'StartupApproved first byte 3 means disabled' {
            $script:Cim['Win32_StartupCommand'] = [pscustomobject]@{
                Name     = 'Steam'
                Command  = 'C:\Steam\steam.exe'
                Location = 'HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Run'
                User     = 'testuser'
            }
            $script:ItemProps['HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'] =
                [pscustomobject]@{ Steam = [byte[]](3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0) }
            (Get-PcokStartup)[0].state | Should -Be 'disabled'
        }

        It 'startup without a StartupApproved entry is enabled (default)' {
            $script:Cim['Win32_StartupCommand'] = [pscustomobject]@{
                Name     = 'Medal'
                Command  = 'C:\Medal\Medal.exe'
                Location = 'HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Run'
                User     = 'testuser'
            }
            $script:ItemProps['HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'] =
                [pscustomobject]@{ SomethingElse = [byte[]](2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0) }
            (Get-PcokStartup)[0].state | Should -Be 'enabled'
        }

        It 'StartupApproved first byte 6 means enabled' {
            $script:Cim['Win32_StartupCommand'] = [pscustomobject]@{
                Name     = 'SecurityHealth'
                Command  = '%windir%\system32\SecurityHealthSystray.exe'
                Location = 'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Run'
                User     = 'Public'
            }
            $script:ItemProps['HKLM:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'] =
                [pscustomobject]@{ SecurityHealth = [byte[]](6, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0) }
            (Get-PcokStartup)[0].state | Should -Be 'enabled'
        }

        It 'unknown StartupApproved first byte means unknown' {
            $script:Cim['Win32_StartupCommand'] = [pscustomobject]@{
                Name     = 'Mystery'
                Command  = 'C:\Mystery\mystery.exe'
                Location = 'HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Run'
                User     = 'testuser'
            }
            $script:ItemProps['HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'] =
                [pscustomobject]@{ Mystery = [byte[]](7, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0) }
            (Get-PcokStartup)[0].state | Should -Be 'unknown'
        }

        It 'redacts the current user profile path in the command (case-insensitive)' {
            $profile = $env:USERPROFILE
            $lowerProfile = $profile.ToLowerInvariant()
            $script:Cim['Win32_StartupCommand'] = [pscustomobject]@{
                Name     = 'Discord'
                Command  = '"' + $lowerProfile + '\AppData\Local\Discord\Discord.exe" --start'
                Location = 'HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Run'
                User     = 'testuser'
            }
            $script:ItemProps['HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'] =
                [pscustomobject]@{ Discord = [byte[]](2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0) }
            $rows = Get-PcokStartup
            $rows[0].command | Should -Be '"%USERPROFILE%\AppData\Local\Discord\Discord.exe" --start'
            $rows[0].command | Should -Not -Match ([regex]::Escape($profile))
        }

        It 'redacts profile path only at a path boundary (sibling profile unchanged)' {
            $profile = $env:USERPROFILE
            $sibling = $profile + '2\app.exe'
            $real = $profile + '\AppData\Roaming\App\app.exe'
            $script:Cim['Win32_StartupCommand'] = @(
                [pscustomobject]@{ Name = 'SiblingApp'; Command = '"' + $sibling + '"'; Location = 'HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Run'; User = 'testuser' }
                [pscustomobject]@{ Name = 'RealApp'; Command = '"' + $real + '"'; Location = 'HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Run'; User = 'testuser' }
            )
            $script:ItemProps['HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'] =
                [pscustomobject]@{
                    SiblingApp = [byte[]](2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
                    RealApp    = [byte[]](2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
                }
            $rows = Get-PcokStartup
            ($rows | Where-Object { $_.name -eq 'SiblingApp' }).command | Should -Be ('"' + $sibling + '"')
            ($rows | Where-Object { $_.name -eq 'RealApp' }).command | Should -Be ('"%USERPROFILE%\AppData\Roaming\App\app.exe"')
        }

        It 'Startup folder entry with byte 3 is disabled' {
            $script:Cim['Win32_StartupCommand'] = [pscustomobject]@{
                Name     = 'Foo'
                Command  = 'C:\Foo\foo.exe'
                Location = 'Startup'
                User     = 'testuser'
            }
            $script:ItemProps['HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder'] =
                [pscustomobject]@{ Foo = [byte[]](3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0) }
            (Get-PcokStartup)[0].state | Should -Be 'disabled'
        }

        It 'Startup folder entry without an approved value is enabled' {
            $script:Cim['Win32_StartupCommand'] = [pscustomobject]@{
                Name     = 'Bar'
                Command  = 'C:\Bar\bar.exe'
                Location = 'Common Startup'
                User     = 'Public'
            }
            $script:ItemProps['HKLM:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder'] =
                [pscustomobject]@{ Other = [byte[]](2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0) }
            (Get-PcokStartup)[0].state | Should -Be 'enabled'
        }

        It 'Startup folder value Foo.lnk matches entry named Foo' {
            $script:Cim['Win32_StartupCommand'] = [pscustomobject]@{
                Name     = 'Foo'
                Command  = 'C:\Foo\foo.exe'
                Location = 'Startup'
                User     = 'testuser'
            }
            $script:ItemProps['HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder'] =
                [pscustomobject]@{ 'Foo.lnk' = [byte[]](3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0) }
            (Get-PcokStartup)[0].state | Should -Be 'disabled'
        }

        It 'Startup folder value Foo matches entry named Foo.lnk' {
            $script:Cim['Win32_StartupCommand'] = [pscustomobject]@{
                Name     = 'Foo.lnk'
                Command  = 'C:\Foo\foo.exe'
                Location = 'Startup'
                User     = 'testuser'
            }
            $script:ItemProps['HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder'] =
                [pscustomobject]@{ Foo = [byte[]](2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0) }
            (Get-PcokStartup)[0].state | Should -Be 'enabled'
        }

        It 'access denied on Win32_StartupCommand returns empty array and records error' {
            $script:CimFail = @('Win32_StartupCommand')
            $r = New-PcokResult -Kind 'windows-state'
            $rows = Get-PcokStartup -Result $r
            $rows.GetType().IsArray | Should -BeTrue
            $rows.Count | Should -Be 0
            $r.errors.Count | Should -Be 1
            $r.errors[0].source | Should -Be 'WindowsState.Get-PcokStartup'
        }
    }

    Context 'Power' {
        It 'extracts active scheme GUID from English output by regex' {
            $script:PcfgActive = 'Power Scheme GUID: 381b4222-f694-41f0-9685-ff5bb260df2e  (Balanced)'
            $script:PcfgList = "Power Scheme GUID: 381b4222-f694-41f0-9685-ff5bb260df2e  (Balanced) *"
            $p = Get-PcokPower
            $p.activeSchemeGuid | Should -Be '381b4222-f694-41f0-9685-ff5bb260df2e'
            $p.activeScheme | Should -Be 'Balanced'
        }

        It 'extracts active scheme GUID from Spanish output by regex' {
            $script:PcfgActive = 'GUID de combinación de energía: 381b4222-f694-41f0-9685-ff5bb260df2e  (Equilibrado)'
            $script:PcfgList = "Power Scheme GUID: 381b4222-f694-41f0-9685-ff5bb260df2e  (Equilibrado) *"
            $p = Get-PcokPower
            $p.activeSchemeGuid | Should -Be '381b4222-f694-41f0-9685-ff5bb260df2e'
            $p.activeScheme | Should -Be 'Equilibrado'
        }
    }

    Context 'Security' {
        It 'DeviceGuard access denied yields vbs available=false with note and does not throw' {
            $script:CimFail = @('Win32_DeviceGuard')
            Mock Get-MpComputerStatus { [pscustomobject]@{ AntivirusEnabled = $true; RealTimeProtectionEnabled = $true } }
            $r = New-PcokResult -Kind 'windows-state'
            { Get-PcokSecurity -IsAdmin $false -Result $r } | Should -Not -Throw
            $s = Get-PcokSecurity -IsAdmin $false -Result $r
            $s.vbs.available | Should -BeFalse
            $s.vbs.note | Should -Be 'access denied'
        }

        It 'reports VBS status when DeviceGuard is readable' {
            $script:Cim['Win32_DeviceGuard'] = [pscustomobject]@{
                VirtualizationBasedSecurityStatus = 2
                SecurityServicesRunning           = [uint32[]]@(1, 2)
            }
            Mock Get-MpComputerStatus { [pscustomobject]@{ AntivirusEnabled = $true; RealTimeProtectionEnabled = $true } }
            $s = Get-PcokSecurity -IsAdmin $true
            $s.vbs.available | Should -BeTrue
            $s.vbs.status | Should -Be 2
            $s.vbs.servicesRunning.Count | Should -Be 2
        }
    }

    Context 'Peripherals' {
        It 'returns empty arrays when no keyboards or mice' {
            $script:Pnp = @()
            $p = Get-PcokPeripherals
            $p.keyboards.GetType().IsArray | Should -BeTrue
            $p.mice.GetType().IsArray | Should -BeTrue
            $p.keyboards.Count | Should -Be 0
            $p.mice.Count | Should -Be 0
        }

        It 'detects mouse acceleration from MouseSpeed and thresholds' {
            $script:Pnp = @()
            $script:ItemProps['HKCU:\Control Panel\Mouse'] = [pscustomobject]@{ MouseSpeed = '1'; MouseThreshold1 = '6'; MouseThreshold2 = '10' }
            $script:ItemProps['HKCU:\Control Panel\Keyboard'] = [pscustomobject]@{ KeyboardDelay = '1'; KeyboardSpeed = '31'; InitialKeyboardIndicators = '2' }
            $p = Get-PcokPeripherals
            $p.mouseSettings.accelerationEnabled | Should -BeTrue
            $p.mouseSettings.mouseSpeed | Should -Be '1'
            $p.mouseSettings.threshold1 | Should -Be '6'
            $p.mouseSettings.threshold2 | Should -Be '10'
        }

        It 'reports acceleration disabled when MouseSpeed is 0' {
            $script:Pnp = @()
            $script:ItemProps['HKCU:\Control Panel\Mouse'] = [pscustomobject]@{ MouseSpeed = '0'; MouseThreshold1 = '0'; MouseThreshold2 = '0' }
            $p = Get-PcokPeripherals
            $p.mouseSettings.accelerationEnabled | Should -BeFalse
        }
    }
}
