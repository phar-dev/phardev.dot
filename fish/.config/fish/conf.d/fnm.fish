# fnm
set -l fnm_dir "$HOME/.local/share/fnm"
if test -d "$fnm_dir"
    fish_add_path "$fnm_dir"
    if command -q fnm
        fnm env | source
    end
end
