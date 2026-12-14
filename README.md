# Mac setup

[install.sh](install.sh) signs you in to GitHub and runs the `Setup.command` file from a project you have access to. You can start on a Mac without Git or GitHub CLI installed.

## Run in Terminal

Accept the project invitation first. Replace `OWNER/REPO` with the GitHub repository name your collaborator gave you. Only run this for a project you trust. Its installer runs with your Mac account’s permissions.

```sh
curl -qfsSL https://raw.githubusercontent.com/joseph-bakke/waiting-setup/main/install.sh | /bin/zsh -fs -- OWNER/REPO
```

If GitHub asks you to sign in, use the account that received the invitation. Return to the same Terminal window and follow the project’s instructions.

## What runs on your Mac

1. The launcher looks for GitHub CLI (`gh`). If needed, it downloads a temporary copy for Apple silicon or Intel and checks its SHA-256 checksum.
2. It uses GitHub CLI to download `Setup.command` from the root of the project’s default branch.
3. It checks that the file contains a script that zsh can parse, then runs it. The project controls what gets installed.
4. When the installer exits, the launcher removes its temporary files.

## Inspect the code first

Read [the launcher](install.sh) and the project’s `Setup.command` on GitHub. To review and run the same copy of the launcher, download it into an empty folder.

```sh
curl -qfsSL https://raw.githubusercontent.com/joseph-bakke/waiting-setup/main/install.sh -o install.sh
less install.sh
```

Press **Q** to leave the viewer. When you’re ready, replace `OWNER/REPO` as above and run the saved file.

```sh
/bin/zsh -f install.sh OWNER/REPO
```
