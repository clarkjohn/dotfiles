# clarkjohn's dotfiles

dotfiles for macOS and Linux development based on Mathias dotfiles https://github.com/mathiasbynens/dotfiles

dotfiles are managed using a local bare Git repository described here https://developer.atlassian.com/blog/2016/02/best-way-to-store-dotfiles-git-bare-repo/

The sections below summarize the setup and migration steps from that article, adapted to this repo's `dotfiles` function (defined in `.aliases`).

## Starting from scratch

If you haven't been tracking your configurations in a Git repository before, you can start using this technique with:

```bash
git init --bare "$HOME/.cfg"
function dotfiles() { command git --git-dir="$HOME/.cfg/" --work-tree="$HOME" "$@"; }
dotfiles config --local status.showUntrackedFiles no
```

- The first line creates `~/.cfg`, a bare Git repository that tracks your files.
- The `dotfiles` function (persisted in `.aliases` with completion in `.bash_profile`) is used instead of regular `git` when working with dotfiles.
- `status.showUntrackedFiles no` hides files you are not explicitly tracking yet.

After setup, any file within `$HOME` can be versioned with normal Git commands by replacing `git` with `dotfiles`:

```bash
dotfiles status
dotfiles add .vimrc
dotfiles commit -m "Add vimrc"
dotfiles add .bashrc
dotfiles commit -m "Add bashrc"
dotfiles push
```

## Installing onto a new system

Clone your dotfiles into a bare repository in a dot folder under `$HOME`:

```bash
git clone --bare <git-repo-url> "$HOME/.cfg"
```

Define the `dotfiles` helper in the current shell (once checked out, `.aliases` provides it automatically):

```bash
function dotfiles() { command git --git-dir="$HOME/.cfg/" --work-tree="$HOME" "$@"; }
```

Check out the actual content from the bare repository to `$HOME`:

```bash
dotfiles checkout
```

If that fails with something like:

```text
error: The following untracked working tree files would be overwritten by checkout:
    .bashrc
    .gitignore
Please move or remove them before you can switch branches.
Aborting
```

Then back up the files you care about, remove the ones you do not, or move the conflicting files into a backup folder:

```bash
mkdir -p .config-backup && \
dotfiles checkout 2>&1 | grep -E "\s+\." | awk '{print $1}' | \
xargs -I{} mv {} .config-backup/{}
```

Re-run the checkout if you had problems:

```bash
dotfiles checkout
```

Set `showUntrackedFiles` to `no` for this specific repository:

```bash
dotfiles config --local status.showUntrackedFiles no
```

From then on, manage dotfiles with:

```bash
dotfiles status
dotfiles add .vimrc
dotfiles commit -m "Add vimrc"
dotfiles add .bashrc
dotfiles commit -m "Add bashrc"
dotfiles push
```

Complete bootstrap snippet:

```bash
git clone --bare <git-repo-url> "$HOME/.cfg"
function dotfiles() {
    command git --git-dir="$HOME/.cfg/" --work-tree="$HOME" "$@"
}
mkdir -p .config-backup
if dotfiles checkout; then
    echo "Checked out dotfiles."
else
    echo "Backing up pre-existing dotfiles."
    dotfiles checkout 2>&1 | grep -E "\s+\." | awk '{print $1}' | xargs -I{} mv {} .config-backup/{}
    dotfiles checkout
fi
dotfiles config --local status.showUntrackedFiles no
```
