<p align="center">
  <img src="https://raw.githubusercontent.com/Cyber-X9/Nutriex/refs/heads/main/assets/C%C3%B3pia%20de%20Nutriex%20Hub_20261230_124010_0000.png" alt="Nutriex Hub — Launch date: January 5, 2027" width="100%" />
</p>

# Nutriex Hub

Official launch scheduled for **January 5, 2027, at 14:20 BRT** (following the testing and bug-fixing cycle from January 2 to January 4). Focused on stability, clean architecture, and a straightforward release without artificial hype.

## Repository Structure

* `Nutriex/Loader/` — core initialization (`Main.lua`), security layer (`Nutriex Security`), and configuration
* `Nutriex/Library/` — UI library under development on the `Interface` branch (`Core/`, `Modules/`, `UI/`, and `init.lua`)
* `Nutriex/Modules/` — feature modules (including `ProtectionTab` and safe spot markers)

## Loading Flow (Template)

1. `Loader/Main.lua` validates the environment and fetches the required modules.
2. `Nutriex Security` checks integrity before exposing the interface.
3. `Library/init.lua` builds the UI and attaches the active modules.

## Status & Schedule

| Stage | Window | Goal |
| :--- | :--- | :--- |
| Holiday break | Dec 31, 2026 – Jan 1, 2027 | No code changes |
| QA & fixes | Jan 2, 2027 – Jan 4, 2027 | Executor testing, anti-tamper checks, and build freeze |
| Launch | Jan 5, 2027 (14:20 BRT) | Release on ScriptBlox and RScripts |
