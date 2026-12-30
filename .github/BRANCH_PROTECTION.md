# GitHub branch protection — P1.6

The CI workflow and PR template are in the repository. **Branch protection is a GitHub repository
setting and cannot be applied from a committed file.** A repository administrator must apply it
with the GitHub UI or the API below.

## Required settings

| Setting | `main` | `develop` |
|---|---|---|
| Require a pull request before merging | Yes | Yes |
| Required approvals | 1 | 1 |
| Dismiss stale approvals when new commits are pushed | Yes | Yes |
| Require status checks to pass | Yes | Yes |
| Require branches to be up to date before merging | Yes | Yes |
| Required checks | `Analyze and test`, `Release manifest audit` | `Analyze and test`, `Release manifest audit` |
| Require conversation resolution | Yes | Yes |
| Disable force pushes | Yes | Yes |
| Disable deletions | Yes | Yes |
| Include administrators | Yes | Yes |

`main` stays release-only and is merged only by the Approver. `develop` is the integration branch.
Phase 1 branches may merge incrementally after review; Phase 2 branches stay unmerged until the
Phase 3 checkpoint (R-019).

## Apply with GitHub CLI

Requires a repository administrator token with `administration:write` (the commands below use the
default `gh` login). The JSON payload sets required checks by check name. The workflow must have
run at least once on each branch before GitHub can list the check names.

```bash
for branch in main develop; do
  gh api --method PUT "repos/lyndon-bot/chakra/branches/${branch}/protection" \
    -H "Accept: application/vnd.github+json" \
    --input - <<JSON
{
  "required_status_checks": {
    "strict": true,
    "contexts": ["Analyze and test", "Release manifest audit"]
  },
  "enforce_admins": true,
  "required_pull_request_reviews": {
    "required_approving_review_count": 1,
    "dismiss_stale_reviews": true,
    "require_code_owner_reviews": false
  },
  "restrictions": null,
  "required_conversation_resolution": true,
  "required_linear_history": false,
  "allow_force_pushes": false,
  "allow_deletions": false
}
JSON
done
```

## Evidence to record after applying

- [ ] `main` and `develop` protection enabled with the settings above.
- [ ] A test PR shows both required checks; a failing `flutter analyze` or `flutter test` blocks
  merge.
- [ ] Required checks appear by exact workflow job name (`Analyze and test`,
  `Release manifest audit`).
- [ ] No direct push to either protected branch is possible.

Record the date and administrator in `docs/agents/PROGRESS.md`. Until this is done, P1.6 is
**partially complete** even though the CI workflow and PR template are committed.
