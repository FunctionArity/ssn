Stage all unstaged files, generate a commit message based on changes, and commit to the current branch.

1. Run `git status` to see all unstaged and untracked files.

2. Run `git add -A` to stage all changes.

3. Run `git diff --cached` to see what will be committed and analyze the changes.

4. Based on the changed files and their content, generate a concise commit message following these rules:
   - Start with an action word (add, fix, update, remove, refactor, test, docs, style, config, deps, etc.)
   - Keep it under 72 characters
   - Use imperative mood ("add feature" not "added feature")
   - Be specific about what changed
   - Examples:
     * "add tenant isolation test for users index"
     * "fix users controller order to match UI behavior"
     * "update user schema in OpenAPI documentation"
     * "test: add test case for api users controller"

5. Create the commit with the generated message using:
   `git commit -m "<message>"`

6. Display a success message showing:
   - The commit hash (first 7 characters)
   - The commit message
   - Number of files changed
   - Lines added/removed (if significant)
