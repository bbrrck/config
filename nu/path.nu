let os_name = ($nu.os-info | get name);
match $os_name {
    "windows" => {
    },
    "macos" => {
        # --- append to path ---
        # $env.PATH = ($env.PATH | split row (char esep) | append "/path/to/your/new/directory")
        # --- prepend to path ---
        # $env.PATH = ($env.PATH | split row (char esep) | prepend "/path/to/your/new/directory")

        $env.PATH = (
            $env.PATH
            | split row (char esep)
            | prepend "~/.local/bin/"
            | prepend "/usr/local/bin/"
            | prepend "/opt/homebrew/bin/"
            | prepend "/opt/homebrew/opt/arm-none-eabi-binutils/bin/"
        )
    },
    "linux" => {
    },
    _ => {
        print $"Running on an unknown OS: ($os_name)"
    }
}
