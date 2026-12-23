# Rex.app is installed from the dmg (https://rex.superlogical.com), not Homebrew.
link File.expand_path("~/.config/rex") do
  to File.expand_path("cookbooks/rex/files/.config/rex")
  force true
end
