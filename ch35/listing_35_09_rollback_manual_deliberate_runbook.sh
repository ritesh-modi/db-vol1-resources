# DEPLOY WITH: chmod +x <this file> && ./<this file>    # requires DATABRICKS_HOST/TOKEN env vars
#
# Chapter 35, Listing 35.9 - Rollback is manual and deliberate. The runbook lives in docs/runbook.md.
#
# Extracted from the chapter generator script.

# Rollback is manual and deliberate. The runbook lives in docs/runbook.md.

# Step 1: find the previous good release tag.
git fetch --tags
git tag --sort=-creatordate | head -5
#   v1.2.0   (the bad release just deployed)
#   v1.1.3   (the previous known-good)
#   v1.1.2
#   ...

# Step 2: create a new tag that points at the known-good commit.
git checkout v1.1.3
git tag -a v1.2.1 -m "rollback from v1.2.0 (revenue dashboard regression)"
git push origin v1.2.1

# Step 3: the push of v1.2.1 triggers deploy-prod.yml. A reviewer approves.
# The workflow deploys v1.1.3's bundle to prod and announces the rollback.
# Total time from detection to rollback: 5 to 10 minutes.

# Step 4: open a PR reverting the bad change on main so the next release
# does not re-deploy the regression.
git checkout main
git revert <the-bad-merge-sha>
gh pr create --title "revert: retail gold ltv calculation regression from v1.2.0"
