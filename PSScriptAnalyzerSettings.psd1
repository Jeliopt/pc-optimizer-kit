@{
    # The CLI intentionally writes to the host, and Phase 1 is read-only.
    ExcludeRules = @(
        'PSAvoidUsingWriteHost'
        'PSUseShouldProcessForStateChangingFunctions'
    )
}
