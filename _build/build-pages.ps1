# Builds the six service pages, portfolio.html and contacts.html from site-data.json
# and images-manifest.csv. Edit the data, then re-run:  pwsh _build/build-pages.ps1
# (index.html is hand-written and is not touched by this script.)

$ErrorActionPreference = 'Stop'

# Where the enquiry form sends to. Paste the form endpoint from your Formspree account
# (https://formspree.io), e.g. 'https://formspree.io/f/abcdwxyz', then re-run this script.
# While it is empty, the form opens the visitor's email app with the enquiry filled in.
$formEndpoint = 'https://formspree.io/f/mwlbopwp'

# LAUNCH SWITCH. Leave $false while the site is a draft: every page carries "noindex" so
# search engines keep out. On launch day set it to $true and re-run; that removes noindex
# from every page, index.html included. See _build/LAUNCH.md for the rest of the launch steps.
$live = $false

$site = 'https://www.tci.land'
$root = Split-Path $PSScriptRoot -Parent
$data = Get-Content (Join-Path $PSScriptRoot 'site-data.json') -Raw | ConvertFrom-Json
$images = Import-Csv (Join-Path $PSScriptRoot 'images-manifest.csv') | Group-Object slug -AsHashTable
$photoManifest = Join-Path $PSScriptRoot 'web-photos-manifest.csv'
$photos = if (Test-Path $photoManifest) { Import-Csv $photoManifest | Group-Object slug -AsHashTable } else { @{} }
$categories = $data.categories
$projects = $data.projects

function E([string]$s) { [System.Net.WebUtility]::HtmlEncode($s) }
function J($o) { $o | ConvertTo-Json -Depth 6 -Compress }

$label = 'font-mono text-[clamp(0.75rem,1vw,1.125rem)] uppercase tracking-[0.14em]'
$globeMini = @'
<img class="block h-[1.9em] w-auto" src="images/tci-globe-mini.png" width="160" height="125" alt="" />
'@

$robotsMeta = if ($live) { '<meta name="robots" content="index, follow, max-image-preview:large" />' }
              else { '<!-- DRAFT: noindex until launch. Set $live = $true in _build/build-pages.ps1 and re-run. -->' + "`n  " + '<meta name="robots" content="noindex, nofollow" />' }

# Shared <head> extras: social preview, icons, styles. index.html carries a copy of this.
$headShared = @'
  <meta property="og:image" content="https://www.tci.land/images/og-image.jpg" />
  <meta property="og:image:width" content="1200" />
  <meta property="og:image:height" content="630" />
  <meta property="og:image:alt" content="Terrene Craft International – the brass tci globe" />
  <meta property="og:locale" content="en_AU" />
  <meta name="twitter:card" content="summary_large_image" />
  <link rel="icon" href="favicon.ico" sizes="any" />
  <link rel="icon" type="image/png" sizes="32x32" href="images/favicon-32.png" />
  <link rel="apple-touch-icon" href="images/apple-touch-icon.png" />
'@

function Head($title, $description, $path, $jsonLd) {
  @"
<!doctype html>
<html lang="en-AU">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>$(E $title)</title>
  <meta name="description" content="$(E $description)" />
  <link rel="canonical" href="$site/$path" />
  $robotsMeta
  <meta name="theme-color" content="#f7f6f2" />
  <meta property="og:type" content="website" />
  <meta property="og:site_name" content="Terrene Craft International" />
  <meta property="og:title" content="$(E $title)" />
  <meta property="og:description" content="$(E $description)" />
  <meta property="og:url" content="$site/$path" />
$headShared
  <script type="application/ld+json">$jsonLd</script>

  <link rel="preconnect" href="https://fonts.googleapis.com" />
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
  <link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Mono:wght@400&display=swap" rel="stylesheet" />
  <script>document.documentElement.classList.add('js');</script>
  <link rel="stylesheet" href="assets/tailwind.css" />
  <link rel="stylesheet" href="assets/site.css" />
</head>
"@
}

# Shared header pieces (index.html carries a hand-written copy of the same markup)
$navLink = 'block rounded-full px-[clamp(0.55rem,0.9vw,1rem)] py-1.5 transition-colors hover:bg-[#e9e5d8] aria-[current=page]:bg-ink aria-[current=page]:text-white [&.is-here]:bg-ink [&.is-here]:text-white'

# Services dropdown in the header. $currentSlug marks the service page you're on; $overview
# is the link to the services section of the home page ('#services' on index.html itself).
# build-pages.ps1 also writes this into index.html between its services-menu markers.
function ServicesMenu($currentSlug, $overview) {
  $here = if ($currentSlug) { ' is-here' } else { '' }
  $items = $categories | ForEach-Object {
    $aria = if ($_.slug -eq $currentSlug) { ' aria-current="page"' } else { '' }
    "              <li><a class=`"flex gap-3 rounded-xl px-3 py-2.5 transition-colors hover:bg-[#efebdf] focus-visible:bg-[#efebdf] aria-[current=page]:bg-[#efebdf]`" href=`"$($_.slug)`"$aria><span class=`"mt-[0.6em] h-[3px] w-5 shrink-0`" style=`"background:$($_.color)`" aria-hidden=`"true`"></span><span><span class=`"block font-serif text-[1.05rem] leading-snug`">$(E $_.name)</span><span class=`"mt-0.5 block text-[0.8rem] text-mute`">$(E $_.kicker)</span></span></a></li>"
  }
  @"
          <li class="md:relative" data-menu>
            <button type="button" class="$navLink flex items-center gap-1.5$here" aria-expanded="false" aria-controls="services-menu" data-menu-button data-spy="#services">Services<svg class="menu-chevron h-[0.62em] w-[0.62em]" viewBox="0 0 12 8" fill="none" stroke="currentColor" stroke-width="1.8" aria-hidden="true"><path d="M1 1.5 6 6.5l5-5" /></svg></button>
            <div id="services-menu" class="menu-panel absolute inset-x-[max(1rem,3vw)] top-full mt-2 rounded-2xl border border-[#dcd8ca] bg-paper text-[0.95rem] text-ink shadow-[0_22px_48px_-16px_rgba(36,34,27,0.35)] max-h-[calc(100dvh-10.5rem)] overflow-y-auto md:inset-x-auto md:left-0 md:max-h-none md:w-[40rem] md:overflow-visible" data-menu-panel>
              <ul class="grid gap-0.5 p-2 sm:grid-cols-2">
$($items -join "`n")
              </ul>
              <div class="flex flex-wrap items-center justify-between gap-x-6 gap-y-2 border-t border-rule px-5 py-3 text-[0.85rem]">
                <a class="underline decoration-1 underline-offset-4 hover:text-brass" href="$overview">Overview of all services</a>
                <a class="text-body hover:text-ink" href="contacts.html">Not sure which? <span class="underline decoration-1 underline-offset-4">Book a free site inspection</span> <span aria-hidden="true">&rarr;</span></a>
              </div>
            </div>
          </li>
"@
}
$phoneIcon = '<svg class="h-[1.05em] w-[1.05em] text-[#928c6b]" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M22 16.9v3a2 2 0 0 1-2.2 2 19.8 19.8 0 0 1-8.6-3.1 19.5 19.5 0 0 1-6-6A19.8 19.8 0 0 1 2.1 4.2 2 2 0 0 1 4.1 2h3a2 2 0 0 1 2 1.7c.1 1 .4 1.9.7 2.8a2 2 0 0 1-.5 2.1L8.1 9.9a16 16 0 0 0 6 6l1.3-1.3a2 2 0 0 1 2.1-.4c.9.3 1.8.6 2.8.7a2 2 0 0 1 1.7 2z" /></svg>'

function Header($current, $currentSlug) {
  $links = @(
    @{ href = 'portfolio.html'; text = 'Projects'; key = 'portfolio' },
    @{ href = 'index.html#why'; text = 'Why TCI'; key = 'why'; extra = 'hidden md:block' },
    @{ href = 'index.html#faq'; text = 'FAQ'; key = 'faq' },
    @{ href = 'contacts.html'; text = 'Contact'; key = 'contact' }
  ) | ForEach-Object {
    $aria = if ($_.key -eq $current) { ' aria-current="page"' } else { '' }
    "          <li class=`"$($_.extra)`"><a class=`"$navLink`" href=`"$($_.href)`"$aria>$($_.text)</a></li>"
  }
  $nav = @(ServicesMenu $currentSlug 'index.html#services') + @($links)
  @"
<body id="top" class="bg-paper font-sans text-ink antialiased motion-safe:[scroll-behavior:smooth]">
  <a href="#main" class="sr-only focus:not-sr-only focus:fixed focus:left-4 focus:top-4 focus:z-50 focus:bg-white focus:px-3 focus:py-2">Skip to content</a>

  <header id="site-header" class="fixed inset-x-0 top-0 z-40 flex items-center justify-between gap-4 px-[max(1rem,3vw)] py-[max(0.7rem,0.8vw)] text-meta transition-[background-color,box-shadow] duration-300 [&.is-stuck]:bg-paper/90 [&.is-stuck]:shadow-[0_1px_0_#e3e0d6] [&.is-stuck]:backdrop-blur">
    <div class="flex items-center gap-[max(0.75rem,1.4vw)]">
      <a class="home-link is-greet group flex items-center gap-3" href="index.html" aria-label="Terrene Craft International home">
        <img class="home-globe block h-[2.5em] w-auto" src="images/tci-globe-mini.png" width="160" height="125" alt="" />
        <span class="home-word hidden whitespace-nowrap py-1 font-serif text-[1.15em] leading-none xl:inline">Terrene Craft International</span>
      </a>
      <span class="hidden h-7 w-px bg-[#dcd8ca] md:block" aria-hidden="true"></span>
      <nav aria-label="Primary">
        <ul class="flex items-center gap-0.5 rounded-full border border-[#dcd8ca] bg-white/60 p-1">
$($nav -join "`n")
        </ul>
      </nav>
    </div>
    <div class="hidden items-center gap-[max(0.5rem,1vw)] lg:flex">
      <a class="flex items-center gap-2 rounded-full px-3 py-1.5 transition-colors hover:bg-[#e9e5d8]" href="tel:+61432043608">$phoneIcon+61 432 043 608</a>
      <a class="rounded-full bg-ink px-5 py-2 text-white transition-colors hover:bg-[#928c6b]" href="contacts.html">Free site inspection</a>
    </div>
  </header>
"@
}
function Breadcrumb($trail) {
  $items = for ($i = 0; $i -lt $trail.Count; $i++) {
    $t = $trail[$i]
    if ($i -eq $trail.Count - 1) { "<li aria-current=`"page`" class=`"text-body`">$(E $t.text)</li>" }
    else { "<li><a class=`"hover:underline underline-offset-4`" href=`"$($t.href)`">$(E $t.text)</a></li><li aria-hidden=`"true`">/</li>" }
  }
  "<nav aria-label=`"Breadcrumb`"><ol class=`"flex flex-wrap gap-2 $label text-mute`">$($items -join '')</ol></nav>"
}

function Badge($p) {
  $base = 'inline-block rounded-full px-3 py-1 font-mono text-[0.72rem] uppercase tracking-[0.1em]'
  switch ($p.status) {
    'tci' { "<span class=`"$base bg-[#928c6b] text-white`">TCI project</span>" }
    'contracted' {
      $via = if ($p.via) { " · $(E $p.via)" } else { '' }
      "<span class=`"$base border border-[#928c6b] text-[#5e5840]`">Contracted role$via</span>"
    }
    default { "<span class=`"$base border border-dashed border-mute text-mute`">Status to confirm</span>" }
  }
}

function Card($p, [switch]$ShowCategory) {
  $cat = $categories | Where-Object id -eq $p.category
  # Openly licensed location photos lead the gallery, then Jeff's own plans and renders
  $imgs = @($photos[$p.id]) + @($images[$p.id]) | Where-Object { $_ }
  $n = 0
  $slides = foreach ($img in $imgs) {
    $n++
    $current = if ($n -eq 1) { ' is-current' } else { '' }
    if ($img.caption) {
      $ratio = [double]$img.width / [double]$img.height
      $fit = if ($ratio -ge 1.2 -and $ratio -le 1.8) { 'object-cover' } else { 'object-contain' }
      $lic = if ($img.licenseUrl) { "<a class=`"underline underline-offset-2`" href=`"$(E $img.licenseUrl)`" rel=`"license noopener`" target=`"_blank`">$(E $img.license)</a>" } else { E $img.license }
      @"
<figure data-slide class="absolute inset-0 m-0$current">
              <img class="h-full w-full $fit" src="$($img.file)" width="$($img.width)" height="$($img.height)" loading="lazy" alt="Location photo: $(E $img.caption)" title="$(E $img.caption)" />
              <figcaption class="absolute left-2 top-2 max-w-[calc(100%-1rem)] rounded bg-ink/65 px-2 py-1 text-[0.66rem] leading-snug text-white/90 backdrop-blur-sm"><span class="font-mono uppercase tracking-[0.1em] text-[#e6dfc0]">Location photo</span> · <a class="underline underline-offset-2" href="$(E $img.page)" rel="noopener" target="_blank">$(E $img.credit)</a>, $lic<span class="sr-only">. $(E $img.caption)</span></figcaption>
            </figure>
"@
    } else {
      $alt = if ($imgs.Count -gt 1) { "$($p.title), $($p.location) – image $n of $($imgs.Count)" } else { "$($p.title), $($p.location)" }
      "<img data-slide class=`"absolute inset-0 h-full w-full object-contain$current`" src=`"$($img.file)`" width=`"$($img.width)`" height=`"$($img.height)`" loading=`"lazy`" alt=`"$(E $alt)`" />"
    }
  }
  $controls = ''
  if ($imgs.Count -gt 1) {
    $btn = 'grid h-9 w-9 place-items-center rounded-full bg-paper/90 text-ink shadow-sm transition-colors hover:bg-[#928c6b] hover:text-white'
    $controls = "<div class=`"absolute bottom-3 right-3 flex items-center gap-2 font-mono text-[0.75rem]`"><button type=`"button`" data-prev class=`"$btn`" aria-label=`"Previous image of $(E $p.title)`">&larr;</button><span data-counter class=`"rounded-full bg-paper/90 px-2.5 py-1.5 shadow-sm`" aria-live=`"polite`">1 / $($imgs.Count)</span><button type=`"button`" data-next class=`"$btn`" aria-label=`"Next image of $(E $p.title)`">&rarr;</button></div>"
  }
  $catLine = if ($ShowCategory) { "<p class=`"mt-3 text-meta`"><a class=`"underline decoration-1 underline-offset-4`" style=`"text-decoration-color:$($cat.color)`" href=`"$($cat.slug)`">$(E $cat.name)</a></p>" } else { '' }
  $role = if ($p.role) { "<p class=`"mt-3 text-meta text-body`"><span class=`"text-mute`">Role:</span> $(E $p.role)</p>" } else { '' }
  $client = if ($p.client) { "<p class=`"mt-1 text-meta text-body`"><span class=`"text-mute`">Client:</span> $(E $p.client)</p>" } else { '' }
  $quote = if ($p.quote) { "<figure class=`"mt-4 border-l-2 pl-4`" style=`"border-color:$($cat.color)`"><blockquote class=`"font-serif text-lede italic text-body`">&ldquo;$(E $p.quote)&rdquo;</blockquote><figcaption class=`"mt-1 text-meta text-mute`">$(E $p.quoteBy)</figcaption></figure>" } else { '' }
  @"
        <article id="$($p.id)" data-project data-category="$($p.category)" data-status="$($p.status)" class="scroll-mt-28" data-reveal>
          <div data-gallery class="relative aspect-[4/3] overflow-hidden bg-[#ecebe4]">
            $($slides -join "`n            ")
            $controls
          </div>
          <div class="mt-4 flex flex-wrap items-center gap-x-3 gap-y-2">$(Badge $p)<span class="font-mono text-[0.8rem] uppercase tracking-[0.12em] text-mute">$(E $p.location)</span></div>
          <h3 class="mt-3 font-serif text-card-lg">$(E $p.title)</h3>
          <p class="mt-2 text-lede text-body">$(E $p.summary)</p>
          $role
          $client
          $quote
          $catLine
        </article>
"@
}

$legend = @"
<dl class="grid gap-4 text-meta text-body sm:grid-cols-2 lg:max-w-[60em]">
          <div class="flex items-start gap-3"><dt class="shrink-0"><span class="inline-block rounded-full bg-[#928c6b] px-3 py-1 font-mono text-[0.72rem] uppercase tracking-[0.1em] text-white">TCI project</span></dt><dd>Commissioned to Terrene Craft International.</dd></div>
          <div class="flex items-start gap-3"><dt class="shrink-0"><span class="inline-block rounded-full border border-[#928c6b] px-3 py-1 font-mono text-[0.72rem] uppercase tracking-[0.1em] text-[#5e5840]">Contracted role</span></dt><dd>Delivered by Jeff while engaged by another firm. Shown to illustrate his experience, not claimed as a TCI commission.</dd></div>
        </dl>
"@

function ContactSection($serviceId) {
  $book = if ($serviceId) { "contacts.html?service=$serviceId" } else { 'contacts.html' }
  @"
    <section id="contact" class="mt-[max(6rem,12vw)] scroll-mt-24 px-[max(1rem,3vw)]">
      <div class="grid gap-y-10 lg:grid-cols-3 lg:gap-x-[3vw]" data-reveal>
        <div class="lg:col-span-2">
          <p class="flex items-center gap-3 $label text-mute"><span class="h-[6px] w-8 bg-[#4f5539]" aria-hidden="true"></span>Contact</p>
          <h2 class="mt-4 font-serif text-hero">Have a site in mind? Let’s talk.</h2>
          <p class="mt-5 max-w-[30em] text-lede text-body">Tell us about your project. Your first site inspection is free, with no obligation, and no job is too small.</p>
        </div>
        <div class="flex flex-col items-start gap-3 self-end text-card-lg">
          <a class="underline decoration-[#928c6b] decoration-2 underline-offset-[0.2em]" href="tel:+61432043608">+61 432 043 608</a>
          <a class="underline decoration-[#b8a676] decoration-2 underline-offset-[0.2em]" href="mailto:admin@tci.land">admin@tci.land</a>
          <a class="mt-3 inline-flex items-center gap-3 rounded-full bg-ink px-6 py-3 text-meta text-white transition-colors hover:bg-[#928c6b]" href="$book">Book a free site inspection <span aria-hidden="true">→</span></a>
        </div>
      </div>
    </section>
"@
}

$footerLinks = ($categories | ForEach-Object { "<a class=`"underline decoration-2 underline-offset-[0.18em]`" style=`"text-decoration-color:$($_.color)`" href=`"$($_.slug)`">$(E $_.name)</a>" })
# Phones and tablets: call / book buttons stay in reach at the bottom of the screen
$ctaBar = @"
    <div class="h-[4.5rem] lg:hidden" aria-hidden="true"></div>
    <div class="fixed inset-x-0 bottom-0 z-40 flex gap-2 border-t border-rule bg-paper/95 px-4 pb-[max(0.625rem,env(safe-area-inset-bottom))] pt-2.5 backdrop-blur lg:hidden">
      <a class="flex flex-1 items-center justify-center gap-2 rounded-full border border-ink py-2.5 text-meta" href="tel:+61432043608"><span aria-hidden="true">☏</span> Call Jeff</a>
      <a class="flex flex-[2] items-center justify-center rounded-full bg-ink py-2.5 text-meta text-white" href="contacts.html">Book a free site inspection</a>
    </div>
"@

function Footer([switch]$NoBar) {
  $bar = if ($NoBar) { '' } else { $ctaBar }
  @"
  <footer class="mt-[max(5rem,10vw)] px-[max(1rem,3vw)]">
    <div class="relative border-t border-rule">
      <a href="#top" class="absolute right-0 top-0 -translate-y-1/2" aria-label="Back to top">
        <svg class="block h-[max(2.25rem,2.1vw)] w-[max(2.25rem,2.1vw)]" viewBox="0 0 40 40" aria-hidden="true">
          <circle cx="20" cy="20" r="20" fill="#2b2b2b" />
          <path d="M20 11v18M12.5 18.5 20 11l7.5 7.5" fill="none" stroke="#fff" stroke-width="2" />
        </svg>
      </a>
    </div>
    <div class="grid gap-12 pt-[max(2.5rem,2.6vw)] lg:grid-cols-3 lg:gap-x-[3vw]">
      <p class="font-serif text-foot lg:col-span-2 lg:max-w-[24em]">
        We provide practical design solutions for cost effective construction through
        $($footerLinks[0..4] -join ",`n        "), and
        $($footerLinks[5]).
      </p>
      <div class="grid grid-cols-2 gap-x-[max(1.5rem,3vw)] text-meta leading-[2.2]">
        <ul>
          <li><a class="underline decoration-1 underline-offset-4" href="index.html">Home</a></li>
          <li><a class="underline decoration-1 underline-offset-4" href="portfolio.html">Projects</a></li>
          <li><a class="underline decoration-1 underline-offset-4" href="index.html#jeff">Key People</a></li>
          <li><a class="underline decoration-1 underline-offset-4" href="index.html#testimonials">Testimonials</a></li>
        </ul>
        <ul>
          <li><a class="underline decoration-1 underline-offset-4" href="index.html#faq">FAQ</a></li>
          <li><a class="underline decoration-1 underline-offset-4" href="contacts.html">Contact</a></li>
          <li><a class="underline decoration-1 underline-offset-4" href="mailto:admin@tci.land">admin@tci.land</a></li>
          <li><a class="underline decoration-1 underline-offset-4" href="tel:+61432043608">+61 432 043 608</a></li>
        </ul>
      </div>
    </div>
    <div class="mt-[max(3rem,6vw)] flex items-start justify-between gap-6 text-meta">
      <p>© <span data-year>2026</span> DynamIC1 – Terrene Craft International · ABN 93 580 564 044<br />The art of earth, across nations.</p>
      <p class="shrink-0">Gold Coast, Australia</p>
    </div>
    <div class="mt-[max(2rem,3.4vw)] aspect-[1000/400] overflow-hidden" aria-hidden="true">
      <img class="block h-auto w-full opacity-40" src="images/tci-globe-900.jpg" srcset="images/tci-globe-900.jpg 900w, images/tci-globe.jpg 1600w" sizes="94vw" width="1600" height="1246" alt="" loading="lazy" decoding="async" />
    </div>
$bar
  </footer>

  <script src="assets/nav.js"></script>
  <script src="assets/site.js"></script>
</body>
</html>
"@
}

$provider = @{ '@type' = 'ProfessionalService'; name = 'Terrene Craft International'; url = 'https://www.tci.land/'; telephone = '+61432043608' }

# ---------- Service pages ----------
foreach ($cat in $categories) {
  $list = @($projects | Where-Object category -eq $cat.id)
  $tciCount = @($list | Where-Object status -eq 'tci').Count
  $conCount = @($list | Where-Object status -eq 'contracted').Count
  $others = $categories | Where-Object id -ne $cat.id
  $jsonLd = J @(
    @{ '@context' = 'https://schema.org'; '@type' = 'Service'; name = $cat.name; serviceType = $cat.name; description = $cat.description; provider = $provider; areaServed = @('Gold Coast', 'South East Queensland', 'Northern New South Wales', 'Australia'); url = "https://www.tci.land/$($cat.slug)" },
    @{ '@context' = 'https://schema.org'; '@type' = 'BreadcrumbList'; itemListElement = @(
        @{ '@type' = 'ListItem'; position = 1; name = 'Home'; item = 'https://www.tci.land/' },
        @{ '@type' = 'ListItem'; position = 2; name = 'Services'; item = 'https://www.tci.land/#services' },
        @{ '@type' = 'ListItem'; position = 3; name = $cat.name; item = "https://www.tci.land/$($cat.slug)" }) }
  )
  $included = ($cat.included | ForEach-Object { "<li class=`"flex gap-3 border-t border-rule py-3`"><span class=`"mt-[0.6em] h-[6px] w-5 shrink-0`" style=`"background:$($cat.color)`" aria-hidden=`"true`"></span><span>$(E $_)</span></li>" }) -join "`n            "
  $intro = ($cat.intro | ForEach-Object { "<p class=`"mt-5 max-w-[34em] text-lede text-body`">$(E $_)</p>" }) -join "`n          "
  $otherLinks = ($others | ForEach-Object { "<li><a class=`"group flex items-center gap-4 border-t border-rule py-4 font-serif text-card-lg`" href=`"$($_.slug)`"><span class=`"h-[6px] w-8 shrink-0 transition-all duration-300 group-hover:w-14`" style=`"background:$($_.color)`" aria-hidden=`"true`"></span>$(E $_.name)<span class=`"ml-auto font-sans text-meta text-mute transition-transform group-hover:translate-x-1`" aria-hidden=`"true`">→</span></a></li>" }) -join "`n            "
  $cards = ($list | ForEach-Object { Card $_ }) -join "`n"
  $plural = if ($list.Count -eq 1) { 'project' } else { 'projects' }

  $html = (Head $cat.title $cat.description $cat.slug $jsonLd) + (Header 'services' $cat.slug) + @"

  <main id="main" tabindex="-1">
    <section class="px-[max(1rem,3vw)] pt-[max(7rem,9vw)]">
      $(Breadcrumb @(@{ href = 'index.html'; text = 'Home' }, @{ href = 'index.html#services'; text = 'Services' }, @{ text = $cat.name }))
      <div class="mt-[max(2.5rem,4vw)] grid gap-y-12 lg:grid-cols-3 lg:gap-x-[3vw]">
        <div class="lg:col-span-2" data-reveal>
          <p class="flex items-center gap-3 $label text-mute"><span class="h-[6px] w-8" style="background:$($cat.color)" aria-hidden="true"></span>$(E $cat.kicker)</p>
          <h1 class="mt-4 max-w-[14em] font-serif text-hero">$(E $cat.name)</h1>
          $intro
          <p class="mt-6 font-mono text-meta text-mute">$($list.Count) $plural · $tciCount TCI · $conCount contracted</p>
        </div>
        <div data-reveal style="--d:120ms">
          <h2 class="font-serif text-card-lg">What’s included</h2>
          <ul class="mt-4 border-b border-rule text-lede text-body">
            $included
          </ul>
          <a class="mt-6 inline-flex items-center gap-3 rounded-full border border-[#928c6b] px-5 py-2.5 text-meta text-[#5e5840] transition-colors hover:bg-[#928c6b] hover:text-white" href="contacts.html?service=$($cat.id)">Book a free site inspection <span aria-hidden="true">→</span></a>
        </div>
      </div>
    </section>

    <section id="projects" class="mt-[max(5rem,10vw)] scroll-mt-24 px-[max(1rem,3vw)]">
      <div data-reveal>
        <p class="flex items-center gap-3 $label text-mute"><span class="h-[6px] w-8" style="background:$($cat.color)" aria-hidden="true"></span>Projects</p>
        <h2 class="mt-4 font-serif text-display">$(E $cat.name) projects</h2>
        <div class="mt-6">$legend</div>
      </div>
      <div class="mt-[max(3rem,4vw)] grid gap-x-[3vw] gap-y-[max(3.5rem,5vw)] md:grid-cols-2">
$cards
      </div>
    </section>

    <section class="mt-[max(5rem,10vw)] px-[max(1rem,3vw)]">
      <div class="grid gap-y-8 lg:grid-cols-3 lg:gap-x-[3vw]" data-reveal>
        <div>
          <p class="flex items-center gap-3 $label text-mute"><span class="h-[6px] w-8 bg-[#928c6b]" aria-hidden="true"></span>Services</p>
          <h2 class="mt-4 font-serif text-display">Other services</h2>
          <a class="mt-5 inline-block text-meta underline decoration-1 underline-offset-4" href="portfolio.html">View all projects</a>
        </div>
        <ul class="border-b border-rule lg:col-span-2">
            $otherLinks
        </ul>
      </div>
    </section>

$(ContactSection $cat.id)
  </main>

$(Footer)
"@
  Set-Content -Path (Join-Path $root $cat.slug) -Value $html -Encoding utf8
  "built $($cat.slug) ($($list.Count) projects)"
}

# ---------- Portfolio ----------
$chipBase = 'rounded-full border px-4 py-1.5 text-meta transition-colors aria-[pressed=true]:border-[#928c6b] aria-[pressed=true]:bg-[#928c6b] aria-[pressed=true]:text-white border-rule hover:border-[#928c6b]'
$chips = @("<button type=`"button`" data-filter=`"all`" class=`"$chipBase`">All</button>")
$chips += $categories | ForEach-Object { "<button type=`"button`" data-filter=`"$($_.id)`" class=`"$chipBase`">$(E $_.nav)</button>" }
$chips += "<button type=`"button`" data-filter=`"tci`" class=`"$chipBase`">TCI projects</button>"
$chips += "<button type=`"button`" data-filter=`"contracted`" class=`"$chipBase`">Contracted roles</button>"
$ordered = foreach ($c in $categories) { $projects | Where-Object category -eq $c.id }
$allCards = ($ordered | ForEach-Object { Card $_ -ShowCategory }) -join "`n"
$pfDesc = 'Landscape architecture and project management by Terrene Craft International and Jeffrey Allott across Australia, China, Vietnam, Bahrain and Qatar.'
$pfLd = J @{ '@context' = 'https://schema.org'; '@type' = 'CollectionPage'; name = 'Projects'; description = $pfDesc; url = 'https://www.tci.land/portfolio.html'; isPartOf = @{ '@type' = 'WebSite'; name = 'Terrene Craft International'; url = 'https://www.tci.land/' } }

$pf = (Head 'Landscape Architecture Projects | TCI Gold Coast' $pfDesc 'portfolio.html' $pfLd) + (Header 'portfolio') + @"

  <main id="main" tabindex="-1">
    <section class="px-[max(1rem,3vw)] pt-[max(7rem,9vw)]">
      $(Breadcrumb @(@{ href = 'index.html'; text = 'Home' }, @{ text = 'Projects' }))
      <div class="mt-[max(2.5rem,4vw)]" data-reveal>
        <p class="flex items-center gap-3 $label text-mute"><span class="h-[6px] w-8 bg-[#b8a676]" aria-hidden="true"></span>Portfolio</p>
        <h1 class="mt-4 font-serif text-hero">Projects</h1>
        <p class="mt-5 max-w-[38em] text-lede text-body">$(E $pfDesc) Filter by service, or by whether a project was a TCI commission or one of Jeff’s contracted roles.</p>
        <div class="mt-8">$legend</div>
      </div>
      <div class="mt-[max(2.5rem,4vw)] flex flex-wrap items-center gap-2" role="group" aria-label="Filter projects">
        $($chips -join "`n        ")
        <span data-filter-count class="ml-2 font-mono text-meta text-mute" aria-live="polite"></span>
      </div>
    </section>

    <section class="mt-[max(3rem,5vw)] px-[max(1rem,3vw)]" aria-labelledby="all-projects">
      <h2 id="all-projects" class="sr-only">All projects</h2>
      <div class="grid gap-x-[3vw] gap-y-[max(3.5rem,5vw)] md:grid-cols-2 xl:grid-cols-3">
$allCards
      </div>
    </section>

$(ContactSection)
  </main>

$(Footer)
"@
Set-Content -Path (Join-Path $root 'portfolio.html') -Value $pf -Encoding utf8
"built portfolio.html ($($projects.Count) projects)"

# ---------- Contact / enquiry page ----------
function Chip($name, $value, $text, $extra = '') {
  "<label class=`"cursor-pointer`"><input class=`"peer sr-only`" type=`"radio`" name=`"$name`" value=`"$(E $value)`"$extra /><span class=`"block rounded-full border border-[#d6d2c4] px-4 py-2 text-meta transition-colors hover:border-[#928c6b] peer-checked:border-[#928c6b] peer-checked:bg-[#928c6b] peer-checked:text-white peer-focus-visible:outline peer-focus-visible:outline-2 peer-focus-visible:outline-offset-2 peer-focus-visible:outline-ink`">$(E $text)</span></label>"
}
$field = 'mt-2 block w-full rounded-none border-0 border-b border-[#cfcabb] bg-transparent px-0 py-2.5 text-lede text-ink placeholder:text-[#b3ae9f] focus:border-ink focus:shadow-[0_1px_0_#24221b] focus:outline-none'
$fieldLabel = 'block text-meta text-body'
$legendCls = "flex items-center gap-3 $label text-mute"

$serviceChips = @($categories | ForEach-Object { Chip 'Service' $_.name $_.nav " data-service=`"$($_.id)`" required" })
$serviceChips += Chip 'Service' 'Not sure yet' 'Not sure yet' ' data-service="unsure" required'
$whoChips = 'Homeowner', 'Body corporate', 'Developer or builder', 'Architect or consultant', 'Council or government', 'Other' | ForEach-Object { Chip 'I am a' $_ $_ }
$contactChips = 'Phone', 'Email' | ForEach-Object { Chip 'Preferred contact' $_ $_ }
$timingChips = 'As soon as possible', 'In the next 3 months', 'In 3 to 6 months', 'Just exploring' | ForEach-Object { Chip 'Timing' $_ $_ }
$questionCls = 'font-serif text-[clamp(1.6rem,2.6vw,2.6rem)] leading-tight text-ink'
function StepButton($text, [switch]$Skip) {
  $skipAttr = if ($Skip) { ' data-skip' } else { '' }
  "<button type=`"button`" data-next-step$skipAttr class=`"mt-8 hidden items-center gap-2 rounded-full border border-ink px-5 py-2 text-meta transition-colors hover:bg-ink hover:text-white [.js_&]:inline-flex`">$text <span aria-hidden=`"true`">→</span></button>"
}

$ctDesc = 'Book a free, no-obligation site inspection with Gold Coast landscape architect Jeffrey Allott. Tell us about your site and we will arrange a time to visit.'
$ctLd = J @(
  @{ '@context' = 'https://schema.org'; '@type' = 'ContactPage'; name = 'Book a free site inspection'; description = $ctDesc; url = 'https://www.tci.land/contacts.html' },
  @{ '@context' = 'https://schema.org'; '@type' = 'ProfessionalService'; name = 'Terrene Craft International'; url = 'https://www.tci.land/'; telephone = '+61432043608'; email = 'admin@tci.land'
     contactPoint = @{ '@type' = 'ContactPoint'; telephone = '+61432043608'; email = 'admin@tci.land'; contactType = 'sales'; areaServed = 'AU'; availableLanguage = 'English' } }
)

$ct = (Head 'Book a Free Site Inspection | Terrene Craft International' $ctDesc 'contacts.html' $ctLd) + (Header 'contact') + @"

  <main id="main" tabindex="-1">
    <section class="px-[max(1rem,3vw)] pt-[max(7rem,9vw)]">
      $(Breadcrumb @(@{ href = 'index.html'; text = 'Home' }, @{ text = 'Contact' }))
      <div class="mt-[max(2.5rem,4vw)] grid gap-y-16 lg:grid-cols-3 lg:gap-x-[3vw]">
        <div class="lg:col-span-2">
          <p class="$legendCls"><span class="h-[6px] w-8 bg-[#4f5539]" aria-hidden="true"></span>Start a project</p>
          <h1 class="mt-4 font-serif text-hero">Book a free site inspection</h1>
          <p class="mt-5 max-w-[34em] text-lede text-body">Tell us a little about your site and what you have in mind. Jeff will get in touch to arrange a time to visit &mdash; there’s no fee for the inspection, no obligation, and no job is too small.</p>
          <p class="mt-4 text-lede text-body lg:hidden">Prefer to talk? Call <a class="underline decoration-[#928c6b] decoration-2 underline-offset-[0.2em]" href="tel:+61432043608">+61 432 043 608</a></p>

          <form data-enquiry action="$(if ($formEndpoint) { $formEndpoint } else { 'mailto:admin@tci.land' })" method="post" class="mt-[max(3rem,4vw)] max-w-[46rem]">
            <input type="hidden" name="_subject" value="New site inspection enquiry from tci.land" />
            <div class="hidden" aria-hidden="true"><label>Leave this field empty <input type="text" name="_gotcha" tabindex="-1" autocomplete="off" /></label></div>

            <!-- Progress (shown once the script runs; without it every question shows at once) -->
            <div class="hidden [.js_&]:block">
              <div class="flex items-center justify-between font-mono text-meta text-mute">
                <span data-step-count aria-live="polite">Step 1 of 5</span>
                <button type="button" data-back class="invisible underline decoration-1 underline-offset-4 hover:text-ink">&larr; Back</button>
              </div>
              <div class="mt-3 h-[3px] bg-rule" aria-hidden="true"><div data-progress-bar class="h-full w-[20%] bg-[#928c6b] transition-[width] duration-500"></div></div>
            </div>

            <fieldset data-step data-auto tabindex="-1" class="mt-10">
              <legend class="$questionCls">What can we help with?</legend>
              <div class="mt-6 flex flex-wrap gap-2">
                $($serviceChips -join "`n                ")
              </div>
              $(StepButton 'Next')
            </fieldset>

            <fieldset data-step data-auto tabindex="-1" class="mt-10">
              <legend class="$questionCls">Which best describes you?</legend>
              <div class="mt-6 flex flex-wrap gap-2">
                $($whoChips -join "`n                ")
              </div>
              $(StepButton 'Skip' -Skip)
            </fieldset>

            <fieldset data-step data-auto tabindex="-1" class="mt-10">
              <legend class="$questionCls">When are you hoping to start?</legend>
              <div class="mt-6 flex flex-wrap gap-2">
                $($timingChips -join "`n                ")
              </div>
              $(StepButton 'Skip' -Skip)
            </fieldset>

            <fieldset data-step tabindex="-1" class="mt-10">
              <legend class="$questionCls">Tell us about the site</legend>
              <label class="mt-6 $fieldLabel sm:max-w-[22rem]">Where is it? <span class="text-mute">(required)</span>
                <input class="$field" type="text" name="Site location" required autocomplete="address-level2" placeholder="Suburb or address" />
              </label>
              <label class="mt-8 $fieldLabel">What would you like to do? <span class="text-mute">(optional)</span>
                <textarea class="$field resize-y" name="Project details" rows="3" placeholder="A few lines is plenty"></textarea>
              </label>
              $(StepButton 'Next')
            </fieldset>

            <fieldset data-step tabindex="-1" class="mt-10">
              <legend class="$questionCls">How can Jeff reach you?</legend>
              <div class="mt-6 grid gap-8 sm:grid-cols-2 sm:gap-x-8">
                <label class="$fieldLabel">Name <span class="text-mute">(required)</span>
                  <input class="$field" type="text" name="Name" required autocomplete="name" />
                </label>
                <label class="$fieldLabel">Email <span class="text-mute">(required)</span>
                  <input class="$field" type="email" name="email" required autocomplete="email" />
                </label>
                <label class="$fieldLabel">Phone <span class="text-mute">(the quickest way to book a time)</span>
                  <input class="$field" type="tel" name="Phone" autocomplete="tel" />
                </label>
                <fieldset>
                  <legend class="$fieldLabel">Best way to reach you</legend>
                  <div class="mt-3 flex flex-wrap gap-2">
                    $($contactChips -join "`n                    ")
                  </div>
                </fieldset>
              </div>
              <div class="mt-10 flex flex-wrap items-center gap-x-6 gap-y-4">
                <button type="submit" class="inline-flex items-center gap-3 rounded-full bg-ink px-7 py-3.5 text-meta text-white transition-colors hover:bg-[#928c6b] disabled:cursor-wait disabled:opacity-60">Request my free site inspection <span aria-hidden="true">→</span></button>
                <p class="max-w-[22em] text-meta text-mute">No fee, no obligation. We only use your details to reply to your enquiry.</p>
              </div>
            </fieldset>
            <p data-form-status class="mt-6 max-w-[40em] text-lede text-body empty:hidden" role="status" aria-live="polite"></p>
          </form>

          <div data-form-done hidden tabindex="-1" class="mt-[max(3rem,4vw)] max-w-[46rem] border-t-[6px] border-[#928c6b] pt-6 focus:outline-none">
            <div data-done-sent>
              <h2 class="font-serif text-display">Thanks &mdash; your enquiry is on its way.</h2>
              <p class="mt-4 max-w-[34em] text-lede text-body">Jeff will be in touch soon to arrange a time to visit.</p>
            </div>
            <div data-done-mail hidden>
              <h2 class="font-serif text-display">Thanks &mdash; one last step.</h2>
              <p class="mt-4 max-w-[34em] text-lede text-body">Your email app has opened with your enquiry filled in. Press send and it goes straight to Jeff.</p>
              <p class="mt-3 max-w-[34em] text-meta text-mute">Didn’t open? <a data-mail-again class="underline decoration-1 underline-offset-4" href="mailto:admin@tci.land">Try again</a>, or email admin@tci.land directly.</p>
            </div>
            <p class="mt-4 max-w-[34em] text-lede text-body">If it’s urgent, call <a class="underline decoration-[#928c6b] decoration-2 underline-offset-[0.2em]" href="tel:+61432043608">+61 432 043 608</a>.</p>
            <a class="mt-8 inline-block text-meta underline decoration-1 underline-offset-4" href="portfolio.html">Browse our projects in the meantime</a>
          </div>
          <div class="mt-[max(4rem,6vw)] grid max-w-[46rem] gap-10 border-t border-rule pt-8 md:grid-cols-2 md:gap-x-10">
            <div>
              <h2 class="font-serif text-card-lg">What happens next</h2>
              <ol class="mt-4 text-meta text-body">
                <li class="flex gap-3 py-2"><span class="font-mono text-[#928c6b]">01</span><span>Jeff reads your enquiry and gets in touch to arrange a time.</span></li>
                <li class="flex gap-3 py-2"><span class="font-mono text-[#928c6b]">02</span><span>A free site inspection to walk the site and talk through what you need.</span></li>
                <li class="flex gap-3 py-2"><span class="font-mono text-[#928c6b]">03</span><span>A clear fee proposal based on the scope of works, with no obligation to go ahead.</span></li>
              </ol>
            </div>
            <figure class="self-start border-l-2 border-[#928c6b] pl-4 md:mt-11">
              <blockquote class="font-serif text-lede italic text-body">&ldquo;The outcome was to expectations, and above. I unreservedly recommend Jeff and his team.&rdquo;</blockquote>
              <figcaption class="mt-2 text-meta text-mute">Alex Koefman &mdash; Koefman Residence</figcaption>
            </figure>
          </div>
        </div>

        <aside class="hidden self-start lg:block" aria-label="Other ways to get in touch">
          <h2 class="font-serif text-card-lg">Prefer to talk?</h2>
          <div class="mt-4 flex flex-col items-start gap-2 text-card-lg">
            <a class="underline decoration-[#928c6b] decoration-2 underline-offset-[0.2em]" href="tel:+61432043608">+61 432 043 608</a>
            <a class="underline decoration-[#b8a676] decoration-2 underline-offset-[0.2em]" href="mailto:admin@tci.land">admin@tci.land</a>
          </div>
          <p class="mt-3 text-meta text-mute">Gold Coast based, working across South East Queensland, Northern New South Wales and beyond.</p>
        </aside>
      </div>
    </section>
  </main>

$(Footer -NoBar)
"@
Set-Content -Path (Join-Path $root 'contacts.html') -Value $ct -Encoding utf8
"built contacts.html"

# ---------------------------------------------------------------------------------------
# index.html is hand-written: keep its robots line in step with the launch switch
$indexPath = Join-Path $root 'index.html'
$index = Get-Content $indexPath -Raw
$synced = [regex]::Replace($index, '(?s)(<link rel="canonical" href="https://www\.tci\.land/" />\r?\n)(.*?)(\r?\n\s*<meta name="theme-color")', { param($m) $m.Groups[1].Value + '  ' + $robotsMeta + $m.Groups[3].Value })
if ($synced -ne $index) { Set-Content $indexPath $synced -NoNewline -Encoding utf8; 'updated index.html robots line' }

# ...and its Services dropdown, between the services-menu markers
$index = Get-Content $indexPath -Raw
$menu = (ServicesMenu '' '#services').TrimEnd()
$synced = [regex]::Replace($index, '(?s)(<!-- services-menu:start -->).*?(\s*<!-- services-menu:end -->)', { param($m) $m.Groups[1].Value + "`n" + $menu + $m.Groups[2].Value })
if ($synced -notmatch 'services-menu:start') { Write-Warning 'index.html has no services-menu markers; its Services dropdown was not updated' }
elseif ($synced -ne $index) { Set-Content $indexPath $synced -NoNewline -Encoding utf8; 'updated index.html services menu' }

# sitemap.xml, robots.txt and llms.txt
$today = Get-Date -Format 'yyyy-MM-dd'
$pages = @('') + @($categories | ForEach-Object { $_.slug }) + @('portfolio.html', 'contacts.html')
$urls = $pages | ForEach-Object { "  <url><loc>$site/$_</loc><lastmod>$today</lastmod></url>" }
Set-Content (Join-Path $root 'sitemap.xml') -Encoding utf8 -Value @"
<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
$($urls -join "`n")
</urlset>
"@
Set-Content (Join-Path $root 'robots.txt') -Encoding utf8 -Value @"
User-agent: *
Allow: /

Sitemap: $site/sitemap.xml
"@
"built sitemap.xml ($($pages.Count) pages) and robots.txt"

# llms.txt: a plain summary of the practice for AI assistants and answer engines (llmstxt.org)
$llmsServices = $categories | ForEach-Object { "- [$($_.name)]($site/$($_.slug)): $($_.description)" }
Set-Content (Join-Path $root 'llms.txt') -Encoding utf8 -Value @"
# Terrene Craft International (TCI)

> Landscape architecture and landscape project management practice on the Gold Coast, Queensland, Australia. Established in 1998 by Director and Landscape Architect Jeffrey Allott, based on the Gold Coast since 2017. Works across South East Queensland, Northern New South Wales and beyond, with past project work in Australia, China, Nepal, Korea, Vietnam, Bahrain and Qatar. Offers a free, no-obligation site inspection. Slogan: "The art of earth, across nations."

TCI manages landscape works from tender to handover and designs landscapes that are cost effective to build and maintain, for commercial, public, development and residential clients. No job is too small.

## Services

$($llmsServices -join "`n")

## Projects

- [Project portfolio]($site/portfolio.html): $($projects.Count) projects in Australia, China, Vietnam, Bahrain and Qatar, each marked as a TCI commission or one of Jeffrey Allott's contracted roles with other firms.

## Contact

- [Book a free site inspection]($site/contacts.html)
- Phone: +61 432 043 608
- Email: admin@tci.land
- Legal name: DynamIC1 - Terrene Craft International, ABN 93 580 564 044
"@
'built llms.txt'

# assets/tailwind.css (needs Chrome and an internet connection; see build-css.ps1)
& (Join-Path $PSScriptRoot 'build-css.ps1')
