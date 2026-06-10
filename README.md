# AI PowerShell Interpreter

A highly polished, privacy-first AI interpreter that integrates directly into your Windows right-click context menu. It connects to Google's Gemini API to act as your smart command-line assistant, script generator, and local file analyzer.

## Features

- **Windows Integration**: Adds an "Open AI Interpreter Here" option to your right-click context menu.
- **Smart Script Execution**: Tell it what you want to do in plain English. It generates the PowerShell script, shows it to you, and asks for `y/n` confirmation before executing it in your current directory.
- **Google Search Grounding**: Ask it real-world questions, and it will search the live internet to get the answer.
- **Chat Mode**: End your prompt with a question mark (`?`) to enter conversational mode without generating an executable script.
- **Secure File Uploads**: Include text files in your prompt by typing `@filename.txt`.

## Ironclad Privacy & Security

Unlike many AI tools that hoover up your local data, this tool was built with paranoia in mind:
- **Opt-In Only**: It ONLY reads files if you explicitly tag them with `@`.
- **Zero Binary Uploads**: Before reading any tagged file, it aggressively scans the first 1,024 bytes. If it detects a single null byte (`0x00`), it instantly classifies it as a binary/image, throws a hard **BLOCKED** error, and aborts the entire execution loop. Your images and executables will *never* be accidentally sent to the API.

## Installation

1. Go to the [Releases](../../releases) tab and download `AI-PowerShell-Installer.zip`.
2. Extract the files to a permanent location (e.g., `C:\_Personal\AI-Powershell-Interpreter`).
3. Run `setup.ps1` as Administrator.
4. Provide your Google Gemini API key when prompted.
5. That's it! You can now right-click any folder in Windows and select **Open AI Interpreter Here**.

## Requirements
- Windows 10 or 11
- PowerShell 5.1+
- A Google Studio API Key (Gemini)
