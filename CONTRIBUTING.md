# Contributing

Thanks for taking an interest in Civic Waste Assurance Desk.

## Before changing code

- Keep review flags as prompts for human investigation, not verdicts about an authority.
- Preserve the clear distinction between synthetic demo data and official data.
- Explain changes to assumptions, source mappings, or thresholds in the README or method documentation.
- Do not commit downloaded raw data, generated outputs, local environments, credentials, or personal information.

## Suggested workflow

1. Open an issue describing the problem or improvement (small documentation fixes can go straight to a branch).
2. Create a focused branch from `main`.
3. Make the change and update relevant documentation.
4. Run the steps in the README that apply to the change.
5. Push the branch and open a pull request against `main`.
6. Explain what changed, why it changed, and how you checked it. GitHub Actions runs the project check automatically.

## Data and licensing

The code is licensed under MIT. Defra source data remains under its own licence; see the source links in README and retain attribution when reusing that data. Demo data is synthetic and does not represent real councils.
