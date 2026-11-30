# CI workflow

`ci.yml.example` contains the GitHub Actions workflow. It is shipped as an example because the OAuth token used to publish this repository does not have the `workflow` scope.

To enable it:

1. Run `gh auth refresh -s workflow`.
2. Rename `ci.yml.example` to `ci.yml`.
3. Commit and push.

