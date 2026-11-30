@{
    # Keep every built-in rule enabled except the ones below.
    #
    # PSAvoidUsingWriteHost / PSUseShouldProcessForStateChangingFunctions:
    #   the CLI intentionally writes to the host and Phase 1 is read-only.
    # PSUseSingularNouns:
    #   plural domain nouns (Temperatures, Drivers, Peripherals, ...) are part
    #   of the documented API and cannot be renamed without breaking callers.
    # PSUseBOMForUnicodeEncodedFile:
    #   repository scripts are deliberately UTF-8 without BOM.
    # PSAvoidOverwritingBuiltInCmdlets / PSReviewUnusedParameter:
    #   Pester test doubles shadow real cmdlets and accept their parameters.
    # PSAvoidAssignmentToAutomaticVariable:
    #   test fixtures use a "profile" property for startup approval data.
    ExcludeRules = @(
        'PSAvoidUsingWriteHost'
        'PSUseShouldProcessForStateChangingFunctions'
        'PSUseSingularNouns'
        'PSUseBOMForUnicodeEncodedFile'
        'PSAvoidOverwritingBuiltInCmdlets'
        'PSReviewUnusedParameter'
        'PSAvoidAssignmentToAutomaticVariable'
    )
}
