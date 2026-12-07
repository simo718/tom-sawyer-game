// Outils Mixamo : à exécuter DANS un onglet mixamo.com où l'auteur est connecté
// (Claude l'injecte avec javascript_tool). Le script parle à l'API du site avec la session de la page :
// pas de clics, pas de captures d'écran, donc beaucoup moins de tokens.
//
// Ce qui reste à la main (une fois par personnage) :
//   - envoyer le .fbx : « Upload Character » puis file_upload sur le champ fichier caché ;
//   - poser les repères (menton, poignets, coudes, genoux, bassin) et choisir « 2 Chain Fingers (41) ».
//   (Le corps exact de la requête PUT /rig n'est pas encore connu : à capturer au prochain personnage
//    avec window.__journal, voir mixamo.espionner().)
//
// Ensuite tout passe par ici :
//   await mixamo.personnage()                       -> { id, nom } du personnage actif
//   await mixamo.chercher("walking")                -> liste { id, nom, description }
//   await mixamo.telechargerPersonnage("polly-squelette")       -> FBX T-pose avec peau
//   await mixamo.telechargerAnimation(id, "marcher", { surPlace: true })   -> FBX sans peau, 30 i/s
//   await mixamo.telechargerAnimations([{ id, nom, surPlace }, ...])
// Les fichiers arrivent dans le dossier de téléchargement de Chrome (chez l'auteur : le Bureau).

window.mixamo = (() => {
  const entetes = () => ({
    "Authorization": "Bearer " + localStorage.getItem("access_token"),
    "X-Api-Key": "mixamo2",
    "X-Requested-With": "XMLHttpRequest",
    "Content-Type": "application/json",
    "Accept": "application/json",
  });
  const pause = (ms) => new Promise((r) => setTimeout(r, ms));

  async function api(chemin, options = {}) {
    const r = await fetch("https://www.mixamo.com/api/v1" + chemin, { ...options, headers: entetes() });
    if (!r.ok && r.status !== 202) throw new Error(`${options.method || "GET"} ${chemin} -> ${r.status} ${await r.text()}`);
    const t = await r.text();
    return t ? JSON.parse(t) : {};
  }

  async function personnage() {
    const p = await api("/characters/primary");
    return { id: p.primary_character_id, nom: p.primary_character_name };
  }

  async function chercher(texte, limite = 24) {
    const q = encodeURIComponent(texte);
    const r = await api(`/products?page=1&limit=${limite}&order=&type=Motion%2CMotionPack&query=${q}`);
    return r.results.map((p) => ({ id: p.id, nom: p.name, description: p.description, type: p.type }));
  }

  // Attend la fin d'un export, puis lance le téléchargement du fichier.
  async function attendreEtTelecharger(idPerso, nomFichier) {
    for (let i = 0; i < 120; i++) {
      await pause(2000);
      const m = await api(`/characters/${idPerso}/monitor`);
      if (m.status === "completed") {
        // Lien direct vers le stockage d'Amazon : fetch() y est bloqué (CORS), mais un simple lien
        // télécharge le fichier, nommé d'après product_name.
        const a = document.createElement("a");
        a.href = m.job_result;
        document.body.appendChild(a);
        a.click();
        a.remove();
        await pause(3000);
        return nomFichier + ".fbx";
      }
      if (m.status === "failed") throw new Error("export échoué : " + JSON.stringify(m));
    }
    throw new Error("export trop long");
  }

  async function telechargerPersonnage(nomFichier) {
    const p = await personnage();
    await api("/animations/export", {
      method: "POST",
      body: JSON.stringify({
        gms_hash: null,
        preferences: { format: "fbx7_2019", mesh: "t-pose" },
        character_id: p.id, type: "Character", product_name: nomFichier,
      }),
    });
    return attendreEtTelecharger(p.id, nomFichier);
  }

  async function telechargerAnimation(idAnim, nomFichier, { surPlace = false, miroir = false } = {}) {
    const p = await personnage();
    const prod = await api(`/products/${idAnim}?similar=0&character_id=${p.id}`);
    const g = prod.details.gms_hash;
    const hash = {
      "model-id": g["model-id"],
      mirror: miroir,
      trim: g.trim,
      overdrive: 0,
      params: (g.params || []).map((x) => x[1]).join(","),
      "arm-space": g["arm-space"] || 0,
      inplace: surPlace,
    };
    await api("/animations/export", {
      method: "POST",
      body: JSON.stringify({
        gms_hash: [hash],
        preferences: { format: "fbx7_2019", skin: "false", fps: "30", reducekf: "0" },
        character_id: p.id, type: "Motion", product_name: nomFichier,
      }),
    });
    return attendreEtTelecharger(p.id, nomFichier);
  }

  async function telechargerAnimations(liste) {
    const faits = [];
    for (const a of liste) faits.push(await telechargerAnimation(a.id, a.nom, a));
    return faits;
  }

  // Note les requêtes envoyées par le site (pour découvrir un format, ex. PUT /rig).
  function espionner() {
    window.__journal = window.__journal || [];
    if (window.__hook) return "déjà actif";
    window.__hook = true;
    const o = XMLHttpRequest.prototype.open, s = XMLHttpRequest.prototype.send;
    XMLHttpRequest.prototype.open = function (m, u) { this.__m = m; this.__u = u; return o.apply(this, arguments); };
    XMLHttpRequest.prototype.send = function (b) {
      if (String(this.__u).includes("/api/") && this.__m !== "GET")
        window.__journal.push({ m: this.__m, u: this.__u, b: typeof b === "string" ? b.slice(0, 5000) : String(b) });
      return s.apply(this, arguments);
    };
    const f = window.fetch;
    window.fetch = function (u, o = {}) {
      const url = String(u && u.url ? u.url : u);
      if (url.includes("/api/") && o.method && o.method !== "GET")
        window.__journal.push({ m: o.method, u: url, b: typeof o.body === "string" ? o.body.slice(0, 5000) : String(o.body) });
      return f.apply(this, arguments);
    };
    return "actif";
  }

  return { personnage, chercher, telechargerPersonnage, telechargerAnimation, telechargerAnimations, espionner };
})();
"mixamo prêt";
