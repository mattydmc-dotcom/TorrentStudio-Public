import tempfile, time, unittest
from pathlib import Path
import libtorrent as lt
from engine import Engine

class EngineTests(unittest.TestCase):
    def test_local_torrent_download_resume(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp); seed=root/'seed'; seed.mkdir(); payload=b'Torrent Studio test!'*10000
            (seed/'sample.txt').write_bytes(payload)
            fs=lt.file_storage(); lt.add_files(fs,str(seed/'sample.txt')); ct=lt.create_torrent(fs, 16384, lt.create_torrent.v1_only); lt.set_piece_hashes(ct,str(seed))
            torrent=root/'sample.torrent'; torrent.write_bytes(lt.bencode(ct.generate()))
            seeder=Engine(root/'seeder',offline=True); (seeder.downloads/'sample.txt').write_bytes(payload); sk=seeder.add(str(torrent))
            client=Engine(root/'client',offline=True); k=client.add(str(torrent))
            deadline=time.monotonic()+10
            while not seeder.session.is_listening() and time.monotonic()<deadline: time.sleep(.1)
            self.assertTrue(seeder.session.is_listening(), "No listening socket; local network test unavailable")
            deadline=time.monotonic()+45
            while time.monotonic()<deadline:
                seeder.snapshot(); rows=client.snapshot()
                client.handles[k].connect_peer(('127.0.0.1',seeder.session.listen_port()))
                if rows[0]['done']: break
                time.sleep(.2)
            self.assertTrue(client.snapshot()[0]['done']); self.assertEqual((client.downloads/'sample.txt').read_bytes(),payload)
            client.pause(k); client.close(); del client
            restored=Engine(root/'client',offline=True); self.assertIn(k,restored.handles); self.assertTrue(restored.snapshot()[0]['paused']); restored.resume(k); restored.remove(k); restored.close(); seeder.close()
            self.assertTrue((root/'client'/'Download'/'sample.txt').exists())
    def test_magnet(self):
        with tempfile.TemporaryDirectory() as tmp:
            e=Engine(tmp,offline=True); k=e.add('magnet:?xt=urn:btih:0123456789abcdef0123456789abcdef01234567&dn=Test'); self.assertEqual(len(e.snapshot()),1); e.pause(k); e.close(); del e
            e=Engine(tmp,offline=True); self.assertIn(k,e.handles); self.assertTrue(e.snapshot()[0]['paused']); e.remove(k); e.close()
if __name__=='__main__': unittest.main()
