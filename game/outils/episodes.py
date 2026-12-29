"""Les épisodes de la série (clé USB de l'auteur) : la source principale du jeu. La clé est seulement LUE, jamais modifiée.
python game/outils/episodes.py plans [n ...]        une image par plan -> references/episodes/plans/epNN/epNN-MMmSSs.jpg (1280 px), puis les planches
python game/outils/episodes.py planches [n ...]     refait les planches -> references/episodes/plans/planches/epNN-{vue,1,2...}.jpg
python game/outils/episodes.py image n MM:SS [lieu] [nom]   une image en pleine qualité -> references/lieux/<lieu>/epNN-MMmSSs-nom.png
n = numéro du FICHIER de la clé (voir docs/11-index-episodes.md). Rien de tout cela n'est publié (.gitignore)."""
import glob, os, re, shutil, subprocess, sys
from PIL import Image, ImageDraw, ImageFont
P = 'references/episodes/plans'
def ffmpeg():
    x = shutil.which('ffmpeg') or next(iter(glob.glob(os.path.expandvars(r'%LOCALAPPDATA%\Microsoft\WinGet\Packages\Gyan.FFmpeg*\*\bin\ffmpeg.exe'))), None)
    return x or sys.exit("ffmpeg est introuvable (winget install Gyan.FFmpeg)")
def video(n):
    for l in 'DEFGHIJKLMNOPQRSTUVWXYZ':
        f = glob.glob('%s:/Tom Sawyer VF/%02d - *' % (l, n))
        if f: return f[0]
    sys.exit("Épisode %d introuvable : la clé USB « Simo USB » est-elle branchée ?" % n)
def marque(t): return '%02dm%02ds' % (t // 60, t % 60)
def plans(n):
    d = '%s/ep%02d' % (P, n)
    if os.path.exists(d + '/fini.txt'): return
    f = video(n)
    shutil.rmtree(d + '.tmp', ignore_errors=True); os.makedirs(d + '.tmp'); os.makedirs(d, exist_ok=True)
    # une image au début de chaque plan (changement net), et une toutes les 4 s si le plan dure (la caméra glisse sur le décor)
    filtre = "fps=5,scale=1280:-2,select='isnan(prev_selected_t)+gt(scene,0.10)+gte(t-prev_selected_t,4)',showinfo"
    r = subprocess.run([ffmpeg(), '-hide_banner', '-y', '-i', f, '-an', '-vf', filtre, '-fps_mode', 'passthrough', '-q:v', '3', d + '.tmp/%05d.jpg'],
        stderr=subprocess.PIPE, text=True, errors='replace', creationflags=getattr(subprocess, 'BELOW_NORMAL_PRIORITY_CLASS', 0))
    temps = [float(x) for x in re.findall(r'pts_time:\s*([\d.]+)', r.stderr)]
    images = sorted(glob.glob(d + '.tmp/*.jpg'))
    if r.returncode or not images or len(images) != len(temps): sys.exit('ép. %d : échec (%d images, %d temps)\n%s' % (n, len(images), len(temps), r.stderr[-600:]))
    for i, t in zip(images, temps):
        os.replace(i, '%s/ep%02d-%s.jpg' % (d, n, marque(t)))   # deux plans dans la même seconde : le dernier gagne
    shutil.rmtree(d + '.tmp')
    m = re.search(r'Duration: (\d+):(\d+):([\d.]+)', r.stderr); duree = int(m[1]) * 3600 + int(m[2]) * 60 + float(m[3])
    if duree - temps[-1] > 8: print('ATTENTION ép. %d : dernière image à %d s sur %d s' % (n, temps[-1], duree))
    open(d + '/fini.txt', 'w').write('%d plans, %d s' % (len(temps), duree)); print('ép. %02d : %d plans' % (n, len(temps)), flush=True)
def signature(im):
    im.draft("RGB", (160, 90))   # lecture rapide : huit fois moins de points
    return list(im.convert('RGB').resize((12, 8)).tobytes())
def feuille(fs, col, w, sortie):
    h = w * 9 // 16; o = Image.new('RGB', (col * w, -(-len(fs) // col) * h)); d = ImageDraw.Draw(o); p = ImageFont.load_default(15)
    for i, f in enumerate(fs):
        x, y = i % col * w, i // col * h; o.paste(Image.open(f).convert('RGB').resize((w - 2, h - 2)), (x, y))
        t = os.path.basename(f)[5:11].replace('m', ':'); d.rectangle((x, y, x + 46, y + 17), fill='black'); d.text((x + 3, y), t[:5], fill='yellow', font=p)
    o.save(sortie, quality=85)
def planches(n):
    os.makedirs(P + '/planches', exist_ok=True)
    fs = sorted(glob.glob('%s/ep%02d/*.jpg' % (P, n))); vus = []; gardes = []
    for f in fs:   # les dialogues reviennent dix fois au même cadrage : une seule image suffit
        s = signature(Image.open(f))
        if sum(s) < 288 * 14 or any(sum(abs(a - b) for a, b in zip(s, v)) < 288 * 11 for v in vus): continue
        vus.append(s); gardes.append(f)
    for i in range(0, len(gardes), 60): feuille(gardes[i:i + 60], 6, 320, '%s/planches/ep%02d-%d.jpg' % (P, n, i // 60 + 1))
    # la vue d'ensemble montre les lieux : on écarte les gros plans (beaucoup de couleur de peau)
    corps = [f for f in gardes if '01m25s' < os.path.basename(f)[5:11] < '23m10s'] or gardes   # sans le générique
    corps = sorted(sorted(corps, key=peau)[:56]); feuille(corps, 7, 274, '%s/planches/ep%02d-vue.jpg' % (P, n))
def peau(f):
    im = Image.open(f); im.draft("RGB", (160, 90)); b = im.convert("RGB").resize((96, 54)).tobytes()
    return sum(1 for r, g, v in zip(b[::3], b[1::3], b[2::3]) if r > 120 and 1.15 < r / (g + 1) < 1.75 and 1.02 < g / (v + 1) < 1.6)
def image(n, quand, lieu='', nom=''):
    m, s = quand.replace('m', ':').rstrip('s').split(':'); t = int(m) * 60 + float(s) + (0 if '.' in s else 0.9)   # les noms sont arrondis à la seconde d'avant : 0,9 s plus loin, on est sûr d'être dans le plan
    d = 'references/lieux/' + lieu if lieu else 'travail/episodes'; os.makedirs(d, exist_ok=True)
    o = '%s/ep%02d-%s%s.png' % (d, n, marque(int(t)), '-' + nom if nom else '')
    subprocess.run([ffmpeg(), '-v', 'error', '-y', '-ss', str(t), '-i', video(n), '-frames:v', '1', o], check=True); print(o)
if __name__ == '__main__':
    a = sys.argv[1:]
    if not a: sys.exit(__doc__)
    if a[0] == 'image': image(int(a[1]), *a[2:])
    else:
        for n in [int(x) for x in a[1:]] or range(1, 50):
            if a[0] == 'plans': plans(n)
            planches(n)
