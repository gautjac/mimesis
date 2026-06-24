# Mimésis

*Le monde imite l'art sans le savoir.*

Vise n'importe quoi avec la caméra — ton comptoir en désordre, un arrêt d'autobus, la
lumière qui tombe d'une fenêtre, un ami au café — et **Mimésis** trouve l'**unique œuvre
réelle de l'histoire de l'art** dont ta photo est l'écho accidentel : sa composition, sa
palette, son atmosphère. Le comptoir devient une nature morte de Chardin ; l'arrêt
d'autobus, un Hopper. Puis l'app place ta photo **côte à côte** avec l'œuvre, avec le titre,
l'artiste, l'époque, le mouvement, et la phrase qui explique l'écho. Mimésis te flatte pour
t'apprendre à voir.

Native SwiftUI, iOS 17+. Local-first (SwiftData). FR-first québécois.

---

## Ce que ça fait

- **Le miroir** — caméra en direct *et* choix d'une photo existante. Vise, prends la photo ;
  l'image part vers Claude vision (`claude-opus-4-8`, ta propre clé).
- **Le match** — Claude renvoie en **JSON strict** (via `tool_use` forcé `name_the_echo`)
  une seule œuvre réelle : `{ title, artist, year, movement, why }`, où `why` est une phrase
  vive sur l'écho de composition/palette/atmosphère. Le prompt système exige une œuvre
  **réelle et attribuable** — aucune invention, et **aucune URL** (le modèle ne fournit
  jamais d'image).
- **L'image, honnêtement** — Mimésis retrouve la photo de l'œuvre **au moment voulu**, en
  interrogeant l'API Wikipédia (article → vignette/original) à partir du titre + artiste.
  Jamais une URL inventée par le modèle. Si rien n'est trouvé, un **carton de texte** élégant
  s'affiche plutôt qu'une image cassée ou fausse. (Même logique que Le Régal.)
- **Côte à côte** — ta photo et l'œuvre, encadrées comme deux toiles, avec le **glissando** :
  une poignée dorée qu'on glisse pour fondre l'une dans l'autre et *sentir* l'écho.
- **La galerie** — grille de tes diptyques photo↔œuvre (SwiftData), à revisiter, supprimer,
  et **partager** : Mimésis compose une image-diptyque (cartel de musée inclus) à envoyer.
- **Onboarding** léger et sautable qui explique le concept et propose de coller la clé.

## Identité visuelle

Musée, sobre et curatorial : papier **os/parchemin**, murs **vert galerie** profond et
**sang-de-bœuf**, un mince filet d'**or** pour le moment de la reconnaissance. Titres et
cartels en **serif** élégant (New York, via `.serif`) ; chrome d'interface en sans propre.
Cadres dorés autour des œuvres, cartels comme des placards muraux. Respecte « Réduire les
animations » (le glissando reste piloté à la main, jamais animé tout seul).

---

## Construire

Stack native de l'Atelier : **XcodeGen** (`project.yml` → `Mimesis.xcodeproj`).

```bash
brew install xcodegen      # si besoin
./gen.sh                   # = xcodegen generate
xcodebuild -scheme Mimesis \
  -destination 'platform=iOS Simulator,name=iPhone 17' build
xcodebuild -scheme Mimesis \
  -destination 'platform=iOS Simulator,name=iPhone 17' test   # 8 tests de logique pure
```

- Bundle id : `app.atelier.mimesis` · module `Mimesis`
- Signature : `DEVELOPMENT_TEAM=9WZ66DZ69J`, automatique · cible iOS 17.0+ · Swift 5 mode
- Le `.xcodeproj` n'est **pas** committé (généré par XcodeGen).
- La caméra en direct exige un **vrai appareil** ; sur le simulateur, utilise « Choisir une
  photo ».

---

## Clé API — à toi de la coller

Mimésis appelle l'API Anthropic **directement** (URLSession, pas de SDK officiel Swift) avec
**ta propre clé**. Au premier lancement, l'onboarding propose de la coller ; tu peux aussi le
faire (ou l'effacer) dans **Réglages**. Elle est stockée dans le **trousseau** (Keychain),
jamais dans `UserDefaults` ni en clair. Rien ne quitte l'appareil sauf : l'image que tu
demandes explicitement à Claude de regarder (envoyée à `api.anthropic.com` avec l'en-tête
`x-api-key`), et le titre + artiste que Mimésis interroge ensuite auprès de Wikipédia pour
retrouver l'image de l'œuvre.

Modèle : `claude-opus-4-8`, vision + `tool_choice` forcé sur `name_the_echo` pour garantir
un JSON validé `{ title, artist, year, movement, why }`. L'œuvre est **réelle** ; son image
est **retrouvée**, jamais inventée.
