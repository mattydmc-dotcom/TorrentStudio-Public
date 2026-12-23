import sys, os, json
from pathlib import Path
from PySide6.QtCore import QObject, Signal, Slot, Property, QTimer, QUrl, QLockFile
from PySide6.QtGui import QGuiApplication, QFontDatabase, QFont
from PySide6.QtQml import QQmlApplicationEngine
from engine import Engine

class Controller(QObject):
    changed = Signal()
    error = Signal(str)
    def __init__(self, engine):
        super().__init__(); self.e = engine; self._rows = []; self.ticks = 0
        self.timer = QTimer(self); self.timer.timeout.connect(self.refresh); self.timer.start(900)
    @Property('QVariantList', notify=changed)
    def rows(self): return self._rows
    @Slot()
    def refresh(self):
        try:
            self._rows = self.e.snapshot(); self.changed.emit(); self.ticks += 1
            if self.ticks % 20 == 0:
                for k in self.e.handles: self.e.save(k)
            if self.e.errors: self.error.emit('\n'.join(self.e.errors)); self.e.errors.clear()
        except Exception as e: self.error.emit(str(e))
    @Slot(str)
    def add(self, source):
        try:
            self.e.add(source.strip()); self.refresh()
        except Exception as e: self.error.emit(str(e))
    @Slot(QUrl)
    def addFile(self, url):
        if url.isLocalFile(): self.add(url.toLocalFile())
    @Slot(str, str)
    def action(self, action, key):
        if action not in ('pause','resume','remove') or not key: return
        try: getattr(self.e, action)(key); self.refresh()
        except Exception as e: self.error.emit(str(e))
    @Slot(int, int)
    def limits(self, down, up):
        self.e.session.apply_settings({'download_rate_limit': max(0,down)*1024, 'upload_rate_limit': max(0,up)*1024})

def main():
    smoke = '--smoke' in sys.argv
    app = QGuiApplication(sys.argv)
    app.setApplicationName('Torrent Studio')
    base = Path(sys.executable).parent if getattr(sys,'frozen',False) else Path(__file__).parent
    assets = Path(__file__).parent
    root = Path(os.environ.get('TORRENT_STUDIO_TEST_ROOT', base)) if smoke else base
    root.mkdir(parents=True, exist_ok=True)
    lock = QLockFile(str(root / 'torrent-studio.lock')); lock.setStaleLockTime(0)
    if not lock.tryLock(0): return 3
    for p in (assets/'fonts').glob('*.ttf'): QFontDatabase.addApplicationFont(str(p))
    app.setFont(QFont('Jost', 11))
    engine = Engine(root, offline=smoke); controller = Controller(engine)
    qml = QQmlApplicationEngine(); qml.rootContext().setContextProperty('backend',controller)
    qml.load(QUrl.fromLocalFile(str(assets/'ui'/'Main.qml')))
    if not qml.rootObjects(): return 2
    controller.refresh()
    if smoke: QTimer.singleShot(800, app.quit)
    result=app.exec(); controller.timer.stop(); engine.close(); lock.unlock()
    if smoke: (root/'smoke-ok.txt').write_text('ok')
    return result
if __name__ == '__main__': sys.exit(main())
