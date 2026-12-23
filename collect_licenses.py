from importlib.metadata import distributions
from pathlib import Path
import shutil
out=Path('dist/TorrentStudio/licenses');out.mkdir(parents=True,exist_ok=True)
for dist in distributions():
    name=dist.metadata['Name']
    if not name: continue
    for f in dist.files or []:
        if any(x in f.name.lower() for x in ('license','licence','copying','notice','copyright')):
            source=Path(dist.locate_file(f))
            if source.is_file():
                dest=out/name/str(f);dest.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(source,dest)
