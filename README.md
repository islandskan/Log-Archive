# Log Archive Tool
A tool to archive logs on a set schedule. This project is part of [roadmap.sh](https://roadmap.sh/projects/log-archive-tool) DevOps projects.

## Features
- Path validation: Strictly restricts archiving to sub-directories of `/var/log/`, as well as prohibit archiving the whole `/var/log/`
- Test Mode: Includes a `--test` flag to generate dummy logs and verify logic without real data.
- Automated scheduling: Easily add directories to a weekly `cron` schedule via the CLI.
- Disk Management: Automatically deleted archives older than 7 days to prevent disk overflow.
- Safe staging: Uses `/tmp` for compression to avoid recursive "archive-in-archive" loops.
- Help menu: Includes command line option flags `--test`, `--help`, `--schedule`.

## Getting Started

### Instructions

1. Clone repo:
```bash
git clone https://github.com/islandskan/Log-Archive
cd log-archive
```

2. Make the script executable
```bash
chmod +x log-archive.sh
```

4. Create a global symlink (optional):
```bash
sudo ln -sf "$(realpath log-archive.sh)" /usr/local/bin/log-archive
```

3. Execute script
```bash
sudo log-archive <directory_name>
```

#### Options
`--test`        Creates a temporary folder with dummy logs and zips them. Cleans up automatically on exit.
`--schedule`    Performs an archive run and adds a weekly Cron job (Sundays at 00:00)
`--help`        Displays the usage menu

### Example Workflow
1. Verify with Test Mode:
```bash
sudo log-archive test-log --test
```

2. Archive a real directory once:
```bash
sudo log-archive nginx
```

3. Set a weekly schedule:
```bash
sudo log-archive nginx --schedule
```
