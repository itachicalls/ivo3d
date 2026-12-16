"""Read-only snapshot of non-ignored game files, including untracked UIDs."""
import csv
import hashlib
import io
import subprocess
import sys
import zipfile
from pathlib import Path

from PIL import Image, ImageDraw

root = Path(__file__).resolve().parents[1]
source, archive = map(Path, sys.argv[1:3])
def git(*args):
    return subprocess.check_output(['git', *args], cwd=source).decode().strip('\n')

tracked = set(git('ls-files', '-z').strip('\0').split('\0'))
extra = set(git('ls-files', '-o', '--exclude-standard', '-z').strip('\0').split('\0')) - {''}
files = sorted(tracked | extra)
index = root / 'docs' / 'inventory.csv'
index.parent.mkdir(exist_ok=True)
snapshot = archive / 'working-tree.zip'
digest = lambda data: hashlib.sha256(data).hexdigest()
if '--verify' in sys.argv[3:]:
    with index.open(newline='', encoding='utf8') as f, zipfile.ZipFile(snapshot) as z:
        expected = {r['path']: r['sha256'] for r in csv.DictReader(f)}
        if sorted(expected) != files or sorted(z.namelist()) != files:
            raise RuntimeError("File list changed since the snapshot")
        for name, sha in expected.items():
            if digest(z.read(name)) != sha or digest((source / name).read_bytes()) != sha:
                raise RuntimeError(f"Content changed: {name}")
    print(f"Verified {len(files)} files against original inventory and independent archive.")
    sys.exit(0)
rows = []
contact = []
with zipfile.ZipFile(snapshot, 'x', zipfile.ZIP_DEFLATED, compresslevel=1) as z:
    for name in files:
        data = (source / name).read_bytes()
        z.writestr(name, data)
        dimensions = ''
        if name.endswith('.png'):
            image = Image.open(io.BytesIO(data))
            dimensions = '%sx%s' % image.size
            if not name.endswith('_n.png'):
                image.thumbnail((210, 130))
                contact.append((Path(name).stem, image.convert('RGBA')))
        rows.append([name, 'tracked' if name in tracked else 'untracked', len(data), dimensions, digest(data)])
with zipfile.ZipFile(snapshot) as z:
    for name, *_, sha in rows:
        if digest(z.read(name)) != sha or digest((source / name).read_bytes()) != sha:
            raise RuntimeError(name)
with index.open('x', newline='', encoding='utf8') as f:
    writer = csv.writer(f)
    writer.writerow(['path', 'state', 'bytes', 'pixels', 'sha256'])
    writer.writerows(rows)
for start in range(0, len(contact), 42):
    sheet = Image.new('RGB', (1320, 7 * 155), '#362b41')
    draw = ImageDraw.Draw(sheet)
    for i, (name, image) in enumerate(contact[start:start+42]):
        x, y = i % 6 * 220, i // 6 * 155
        sheet.paste(image, (x + (220-image.width)//2, y), image)
        draw.text((x+5, y+132), name, fill='#ffdaa1')
    sheet.save(archive / f'reference-{start}.jpg', quality=91)
print(git('rev-parse', 'HEAD'), len(tracked), 'tracked,', len(extra), 'extra;', len(contact), 'paintings; verified.')
