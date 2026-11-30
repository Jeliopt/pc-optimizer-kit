@{
    # Pester doubles shadow cmdlets, accept framework parameters, and use
    # fixture variables that overlap with PowerShell automatic variables.
    ExcludeRules = @(
        'PSAvoidOverwritingBuiltInCmdlets'
        'PSReviewUnusedParameter'
        'PSAvoidAssignmentToAutomaticVariable'
    )
}
