"""Build the installable ZIP from the addon's explicit load list."""
from pathlib import Path
import re
import sys
import zipfile
from curseforge_upload import verify

name = 'ArcadiaPetPulse'
root = Path(name)
version = re.search(r'version="(\d+\.\d+\.\d+)"', (root/'Core.lua').read_text(encoding='utf8'))[1]
if len(sys.argv)>1 and sys.argv[1] != 'v'+version:
    raise SystemExit('Tag does not match Core.lua')
toc = name+'.toc'
files = [toc, 'CHANGELOG.md'] + (root/toc).read_text(encoding='utf8').splitlines()
if len(set(files)) != len(files) or any(not re.fullmatch(r'(?:Locales/)?[A-Za-z]+\.(?:lua|xml|md|toc)', f) for f in files):
    raise SystemExit('Unexpected or duplicate entry in TOC')
out = Path('dist') / f'{name}-{version}.zip'
out.parent.mkdir(exist_ok=True)
with zipfile.ZipFile(out,'w') as archive:
    for f in sorted(files):
        info = zipfile.ZipInfo(name+'/'+f)
        info.create_system = 3
        info.external_attr = 0o100644 << 16
        archive.writestr(info, (root/f).read_bytes().replace(b'\r\n',b'\n'),zipfile.ZIP_DEFLATED)
verify(out,root,name)
print(out)
