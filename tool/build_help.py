"""Makes website/help.html from the help in the app: python tool/build_help.py"""
import html, json
from pathlib import Path

ROOT = Path(__file__).parent.parent
TEXTS = json.loads((ROOT / 'apps/bizzilla/lib/l10n/app_en.arb').read_text('utf-8'))
# The same topics as in help_screen.dart, apart from the shortcuts.
TOPICS = [('helpStart', 'helpStartText'),
          ('stageColors', 'helpColorsText'), ('stageCompare', 'helpCompareText'),
          ('stageEdit', 'helpEditText'), ('stagePattern', 'helpPatternText'),
          ('helpSaving', 'helpSavingText'), ('helpCstitch', 'helpCstitchText'),
          ('helpThreads', 'helpThreadsText')]


def paragraphs(text):
    out = []
    for part in text.split('\n\n'):
        lines = [html.escape(line, quote=False) for line in part.split('\n')]
        if lines[0].startswith('• '):
            out.append('<ul>' + ''.join(f'<li>{line[2:]}</li>' for line in lines) + '</ul>')
        elif lines[0].startswith('1. '):
            out.append('<ol>' + ''.join(f'<li>{line[3:]}</li>' for line in lines) + '</ol>')
        else:
            out.append('<p>' + '<br>'.join(lines) + '</p>')
    return '\n  '.join(out)


body = '\n\n  '.join(f'<h2>{html.escape(TEXTS[title])}</h2>\n  {paragraphs(TEXTS[text])}' for title, text in TOPICS)
(ROOT / 'website/help.html').write_text(f'''<!DOCTYPE html>
<!-- Made by tool/build_help.py. Don't edit it. -->
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Help: Bizzilla</title>
<meta name="description" content="How to turn a photo into a cross stitch pattern with Bizzilla.">
<link rel="icon" href="icon.png">
<link rel="stylesheet" href="style.css">
</head>
<body>
<main>
  <p><a href="index.html">Bizzilla</a></p>
  <h1>Help</h1>

  {body}
</main>
<footer>
  <p><a href="index.html">Home page</a> · <a href="privacy.html">Privacy policy</a></p>
</footer>
</body>
</html>
''', 'utf-8', newline='\n')
