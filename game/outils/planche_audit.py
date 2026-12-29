"""Planche de preuves pour l'auditeur : l'animé à gauche, le jeu à droite.
python game/outils/planche_audit.py lieu [...]   -> travail/audit/<lieu>.jpg   (« tout » = tous les lieux)
Les images de l'animé restent dans references/ et travail/, jamais publiées. Aucune image Gemini ici.
Les images epNN-MMmSSs viennent des épisodes de la clé (index : docs/11-index-episodes.md) ; elles sont environ 30 % trop sombres."""
import glob, os, sys
from PIL import Image, ImageDraw
P = 'references/episodes/planches/'
def ep(nom, *cases):   # cases (colonne, ligne) d'une planche d'épisode de 4 x 4 images
    return [(P + nom, c) for c in cases]
L = 'references/lieux/'
LIEUX = {   # lieu : (images de l'animé, vues du jeu)
 'polly': (['references/episodes/plans/ep%s/ep%s-%s.jpg' % (e, e, t) for e, t in (('47', '03m17s'), ('32', '22m53s'), ('25', '11m26s'), ('26', '02m11s'), ('09', '05m29s'), ('25', '08m53s'), ('39', '15m28s'))], 'depart,polly-*'),
 'interieur': (['references/episodes/plans/ep%s/ep%s-%s.jpg' % (e, e, t) for e, t in (('09', '08m47s'), ('35', '19m22s'), ('49', '05m11s'), ('49', '05m15s'), ('31', '16m53s'), ('39', '02m49s'), ('26', '05m21s'), ('09', '05m51s'))], 'interieur-*'),
 'becky': (ep('ep03-un-grand-amour.jpg', (0, 2), (2, 2), (3, 1)) + ep('ep05-becky.jpg', (1, 1)) + [L + 'maison-thatcher/*.png'], 'becky-*'),
 'manoir': ([L + 'maison-veuve-douglas/maison-douglas-' + n + '.png' for n in ('grille-facade', 'toit-mansarde', 'jardin-nuit-tom', 'facade-nuit-tom', 'huck-descend-facade', 'perron-nuit-tom-huck', 'balcon-huck')], 'douglas*,est-manoir'),
 'cabane': (ep('ep06-la-maison-de-huck.jpg', (2, 1), (1, 3), (2, 3)) + ep('ep05-becky.jpg', (2, 3)) + ep('ep13-je-veux-etre-pirate.jpg', (1, 2)) + ep('ep29-au-revoir-lisette.jpg', (1, 0)) + [L + 'cabane-de-huck/*.*'], 'cabane*,clairiere,bois'),
 'ile': ([L + 'ile-jackson/ep*m*.png'] + ep('ep10-le-tresor.jpg', (2, 2), (0, 3), (1, 3)) + ep('ep14-les-pirates-ne-vont-pas-a-l-ecole.jpg', (0, 0), (3, 0), (3, 1), (1, 2), (0, 3)) + ep('ep15-l-aventure.jpg', (1, 0), (1, 1), (3, 1), (3, 0)), 'ile*'),
 'maisons': (ep('ep02-jeux-de-mains.jpg', (0, 0), (1, 2), (3, 3)) + ep('ep06-la-maison-de-huck.jpg', (1, 2)) + ep('ep10-le-tresor.jpg', (3, 0)) + ep('ep29-au-revoir-lisette.jpg', (3, 1), (1, 3)) + [L + 'rue-principale/ep01-1878*', L + 'rue-principale/ep01-1876*', L + 'maison-tante-polly/ep01-1884*', L + 'palissade/photo-tv*'], 'maisons'),
 'rue': ([L + 'rue-principale/' + n + '*' for n in ('boulangerie', 'ep01-1877', 'ep01-1881', 'ep01-1882', 'ep01-1914', 'ep01-1915', 'ep10', 'photo-tv-banque', 'rue-principale-persp')] + ep('ep02-jeux-de-mains.jpg', (3, 3)) + ep('ep26-lisette.jpg', (0, 3), (1, 3)) + ep('ep14-les-pirates-ne-vont-pas-a-l-ecole.jpg', (3, 3)) + [L + 'puits/ep*m*.png'], 'rue-*,place,est-rue'),
 'quai': ([L + 'debarcadere/*.png', L + 'debarcadere/vignette-ep21.jpg'] + ep('ep26-lisette.jpg', (2, 1), (3, 1), (0, 2), (2, 2), (3, 2)), 'quai*'),
 'ecole': ([L + 'ecole/ep01-1895*', L + 'ecole/ep01-1901*', L + 'ecole/photo-tv*'] + ep('ep06-la-maison-de-huck.jpg', (1, 1)), 'ecole'),
 'eglise': ([L + 'eglise/ep01*', L + 'eglise/photo*', L + 'rue-principale/ep01-1883*', L + 'cimetiere/*.png'], 'eglise*,cimetiere'),
 'pont': ([L + 'pont-couvert/*.png'], 'pont-couvert*'),
 'nature': (ep('ep13-je-veux-etre-pirate.jpg', (2, 2), (3, 2), (0, 3)) + ep('ep06-la-maison-de-huck.jpg', (0, 2)) + ep('ep15-l-aventure.jpg', (1, 1)) + [L + 'bois-collines/ep01-190[034]*', L + 'fleuve-mississippi/tom-becky*', L + 'fleuve-mississippi/ep01-1910*'], 'bois,depart,becky-chemin'),
}
def ouvrir(x):
    if isinstance(x, tuple):
        im = Image.open(x[0]).convert('RGB'); c, l = x[1]
        return [(os.path.basename(x[0])[:4] + ' case %d,%d' % (c + 1, l + 1), im.crop((5 + c * 294.3, 46 + l * 220.3, 295 + c * 294.3, 261 + l * 220.3)))]
    r = []
    for f in sorted(glob.glob(x)):
        im = Image.open(f).convert('RGB')
        if 'photo-tv' not in f:   # retire les bandes noires des captures
            b = im.convert('L').point(lambda v: 255 if v > 14 else 0).getbbox(); im = im.crop(b) if b else im
        r.append((os.path.basename(f)[:44], im))
    return r
def coller(ims, w, h):
    o = Image.new('RGB', (w * 2, max(1, (len(ims) + 1) // 2) * (h + 18)), 'white'); d = ImageDraw.Draw(o)
    for i, (n, im) in enumerate(ims):
        im = im.resize([round(v * min(w / im.width, h / im.height)) for v in im.size])
        o.paste(im, (i % 2 * w, i // 2 * (h + 18) + 16)); d.text((i % 2 * w + 3, i // 2 * (h + 18) + 2), n, fill='black')
    return o
os.makedirs('travail/audit', exist_ok=True)
for lieu in (LIEUX if 'tout' in sys.argv else sys.argv[1:]):
    a, j = LIEUX[lieu]
    A = coller([y for x in a for y in ouvrir(x)], 420, 300)
    J = coller([(os.path.basename(f), Image.open(f).convert('RGB')) for v in j.split(',') for f in sorted(glob.glob('travail/lieux/lieu-' + v + '.png'))], 640, 360)
    o = Image.new('RGB', (A.width + J.width + 10, max(A.height, J.height) + 26), 'white'); d = ImageDraw.Draw(o)
    d.text((5, 6), 'ANIME - ' + lieu, fill='red'); d.text((A.width + 15, 6), 'JEU', fill='red')
    o.paste(A, (0, 26)); o.paste(J, (A.width + 10, 26)); o.save('travail/audit/%s.jpg' % lieu, quality=88); print(lieu, o.size)
