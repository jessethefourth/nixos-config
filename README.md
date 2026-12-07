# Setup

```sh
# 1. Create the repo
mkdir -p ~/nixos-config && cd ~/nixos-config
# copy these files in, then:
cp /etc/nixos/hardware-configuration.nix hosts/nixos/
cp ~/.config/hypr/wallpaper.jpg hypr/      # optional but recommended
git init && git add -A                       # flakes only see git-tracked files!

# 2. Edit git email in home/home.nix, restic repo in hosts/nixos/configuration.nix

# 3. First build (nh isn't installed yet)
sudo nixos-rebuild switch --flake .#nixos
# afterwards:  nh os switch    (alias: rebuild)

# 4. Remove the old hyprland.lua if Home Manager complains about a clobbered file
#    (it is backed up as *.hm-bak automatically)

# 5. Push to a private GitHub repo
gh auth login && gh repo create nixos-config --private --source . --push

# 6. Password store
gpg --full-generate-key
pass init <your-gpg-id>
pass git init && pass git remote add origin <private-repo>
```
