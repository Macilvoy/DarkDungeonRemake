# Community localization

English source: `localization/source/en.json`. Edit source JSON, not generated Lua.
Crowdin imports this file and exports locale JSON to `localization/translations/`.
Run `python tools/build_localization.py` after editing or importing catalogs.
Commit JSON and generated Lua together. English is the fallback for missing entries.

## Crowdin setup
Create a Crowdin project with English as source language, enable community translation,
connect the GitHub repository and select main as the source branch. Configure
translation pull requests for review rather than direct production changes.
The repository contains crowdin.yml; no credentials belong in Git.

Volunteers translate through Crowdin. Preserve placeholders such as {gold}.
Review translations for meaning, length and terminology. Add screenshots and context
in Crowdin as screens stabilize. New languages need font coverage and runtime review
before release. Locale selection UI is not yet implemented.

Use stable semantic keys for new text and full sentences with named placeholders,
not concatenated translated fragments. Do not translate player names or save IDs.
