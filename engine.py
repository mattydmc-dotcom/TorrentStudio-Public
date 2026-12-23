"""Independent libtorrent engine. All methods called on the GUI thread."""
import time
from pathlib import Path
import libtorrent as lt

class Engine:
    def __init__(self, root, offline=False):
        self.root = Path(root).resolve()
        self.state = self.root / 'session'
        self.downloads = self.root / 'Download'
        self.state.mkdir(parents=True, exist_ok=True)
        self.downloads.mkdir(parents=True, exist_ok=True)
        self.session = lt.session({'listen_interfaces': '127.0.0.1:0' if offline else '0.0.0.0:0,[::]:0', 'enable_dht': not offline, 'enable_lsd': not offline, 'enable_upnp': False, 'enable_natpmp': False, 'alert_mask': int(lt.alert.category_t.all_categories)})
        self.handles = {}
        self.errors = []
        self.pending = set()
        for f in self.state.glob('*.resume'):
            try:
                p = lt.read_resume_data(f.read_bytes())
                p.save_path = str(self.downloads)
                self._add(p)
            except Exception as e:
                self.errors.append(f'{f.name}: {e}')

    @staticmethod
    def key(h):
        hashes = h.info_hashes()
        return str(hashes.v1 if hashes.has_v1() else hashes.v2)

    def _add(self, p):
        p.flags |= lt.torrent_flags.duplicate_is_error
        h = self.session.add_torrent(p)
        k = self.key(h)
        self.handles[k] = h
        return k

    def add(self, source):
        if source.startswith('magnet:?'):
            p = lt.parse_magnet_uri(source)
        else:
            p = lt.add_torrent_params()
            p.ti = lt.torrent_info(source)
        p.save_path = str(self.downloads)
        p.flags &= ~lt.torrent_flags.paused
        p.flags &= ~lt.torrent_flags.auto_managed
        k = self._add(p)
        self.save(k)
        return k

    def pause(self, k):
        h = self.handles[k]
        h.unset_flags(lt.torrent_flags.auto_managed)
        h.pause()
        self.save(k)

    def resume(self, k):
        self.handles[k].resume()
        self.save(k)

    def remove(self, k):
        h = self.handles.pop(k)
        self.session.remove_torrent(h)  # Keep downloaded files.
        self.pending.discard(k)
        (self.state / (k + '.resume')).unlink(missing_ok=True)

    def save(self, k):
        if k not in self.pending:
            self.handles[k].save_resume_data(lt.save_resume_flags_t.save_info_dict)
            self.pending.add(k)

    def alerts(self):
        for a in self.session.pop_alerts():
            if isinstance(a, (lt.save_resume_data_alert, lt.save_resume_data_failed_alert)):
                try:
                    k = self.key(a.handle)
                    self.pending.discard(k)
                    if k in self.handles and isinstance(a, lt.save_resume_data_alert):
                        target = self.state / (k + '.resume')
                        tmp = target.with_suffix('.tmp')
                        tmp.write_bytes(lt.write_resume_data_buf(a.params))
                        tmp.replace(target)
                    elif k in self.handles:
                        self.errors.append(a.message())
                except Exception as e:
                    self.errors.append(str(e))
            elif isinstance(a, lt.torrent_error_alert):
                self.errors.append(a.message())

    def snapshot(self):
        self.alerts()
        rows = []
        for k, h in self.handles.items():
            s = h.status()
            paused = bool(s.flags & lt.torrent_flags.paused)
            done = bool(s.is_finished)
            rows.append(dict(key=k, name=s.name or 'Magnet — metadati in attesa', size=s.total_wanted, progress=s.progress, down=s.download_payload_rate, up=s.upload_payload_rate, remaining=max(0,s.total_wanted-s.total_wanted_done), peers=s.num_peers, seeds=s.num_seeds, paused=paused, done=done, seeding=bool(s.is_seeding and not paused), status='In pausa' if paused else ('Completato' if done else ('In download' if s.has_metadata else 'Metadati'))))
        return rows

    def close(self):
        # Drain previous requests, then request fresh resume data.
        for _ in range(2):
            for k in list(self.handles):
                self.save(k)
            deadline = time.monotonic() + 5
            while self.pending and time.monotonic() < deadline:
                self.alerts()
                time.sleep(.025)
            self.alerts()
        if self.pending:
            raise RuntimeError('Salvataggio sessione incompleto')
