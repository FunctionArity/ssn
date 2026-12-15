Run linting and security scanning on the codebase.

This skill checks code quality with RuboCop and scans for security issues with Brakeman.

## Steps:

1. Run RuboCop to check code style and quality:
   `bundle exec rubocop --format json > /tmp/rubocop_report.json 2>&1 || true`

2. Parse the RuboCop output to show:
   - Total files inspected
   - Offenses found by severity (error, warning, convention, refactor, info)
   - Files with most issues
   - Examples of violations (show 3-5 key issues)

3. Run Brakeman to scan for security vulnerabilities:
   `bundle exec brakeman -q -f json > /tmp/brakeman_report.json 2>&1 || true`

4. Parse the Brakeman output to show:
   - Total vulnerabilities found
   - Vulnerabilities by severity (High, Medium, Low)
   - List of key security issues

5. Display a combined report with:
   - 🔍 **RuboCop Results**
     - Offenses by type
     - Files needing attention
     - Sample violations
   - 🔒 **Brakeman Results**
     - Vulnerabilities by severity
     - Key security issues found
   - 📊 **Summary**
     - Total issues to address
     - Priority recommendation

6. Offer options to the user:
   - Option A: Auto-fix RuboCop offenses with `bundle exec rubocop -a`
   - Option B: View full RuboCop report
   - Option C: View full Brakeman report
   - Option D: Done

7. If user chooses auto-fix, run it and show how many files were fixed.

## Notes:

- If no issues found, celebrate the clean code!
- Prioritize security issues (Brakeman) over style issues (RuboCop)
- RuboCop auto-fix is safe for most issues but not all
- Some Brakeman warnings may be false positives and require investigation
