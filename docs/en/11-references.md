# 11 — References

Official tools and repositories referenced by the kit. The kit only stores
versions, URLs and hashes in `tools/tools.json`; it never redistributes
binaries. Always verify the hash before running anything.

## Monitoring and benchmarks

| Tool | License | Official URL |
| --- | --- | --- |
| HWiNFO | Freeware (non-commercial); Pro for commercial use | https://www.hwinfo.com/ |
| OCCT | Freeware (Personal edition) | https://www.ocbase.com/ |
| Cinebench | Freeware | https://www.maxon.net/en/cinebench |
| ThrottleStop | Freeware | https://www.techpowerup.com/download/techpowerup-throttlestop/ |
| CapFrameX | MIT | https://github.com/CXWorld/CapFrameX |
| PresentMon | MIT | https://github.com/GameTechDev/PresentMon |

## Windows configuration references

| Tool | License | Official URL |
| --- | --- | --- |
| WinUtil (Chris Titus Tech) | MIT | https://github.com/ChrisTitusTech/winutil |
| Optimizer (hellzerg) | GPL-3.0 | https://github.com/hellzerg/optimizer |
| Sophia Script for Windows | MIT | https://github.com/farag2/Sophia-Script-for-Windows |

> These are references only, not scripts to run blindly. See `AGENTS.md` and
> `docs/design.md` §12.

## App replacements

| App | License | Official URL |
| --- | --- | --- |
| OBS Studio | GPL-2.0 | https://obsproject.com/ |
| Spotifast | MIT | https://github.com/crmne/spotifast |
| Mumble | BSD-3-Clause | https://www.mumble.info/ |

See the app replacement policy in `AGENTS.md` before proposing a replacement.

## Tool policy

- Only official tools, with version, URL and SHA256 in `tools/tools.json`.
- Show the URL and hash when a tool is missing; never install silently.
- Verify the hash before execution.
