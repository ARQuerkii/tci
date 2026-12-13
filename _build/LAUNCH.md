# Launch checklist for tci.land

Everything else on the SEO checklist is built into the pages. These steps can only happen
at launch, because they depend on the live domain and hosting.

## 1. Before uploading

- [ ] Paste the Formspree endpoint into `$formEndpoint` at the top of `_build/build-pages.ps1`
      (otherwise the enquiry form falls back to opening the visitor's email app).
- [ ] Set `$live = $true` in `_build/build-pages.ps1`, then run `pwsh _build/build-pages.ps1`.
      This removes the `noindex` line from every page, `index.html` included.
- [ ] Check: `Select-String -Path *.html -Pattern noindex` should find nothing.

## 2. Upload

Upload everything in the site folder **except `_build/`**. That includes `favicon.ico`,
`robots.txt`, `sitemap.xml`, `llms.txt`, `assets/` and `images/`.

## 3. Domain and HTTPS (Netlify or Cloudflare Pages)

- [ ] Add both `www.tci.land` (main) and `tci.land` to the site; set `tci.land` to redirect
      to `https://www.tci.land`. The canonical tags and sitemap all use `https://www.tci.land`.
- [ ] Turn on HTTPS and **force HTTPS** (Netlify: "Force HTTPS"; Cloudflare: "Always Use HTTPS").
      Both hosts issue the certificate for free.
- [ ] When changing DNS, **leave the MX records alone** so admin@tci.land email keeps working.
- [ ] Redirect any old tci.land URLs that no longer exist (301), for example
      `about-us.html`, `design-philosophy.html` and `testimonials.html` to the home page,
      until those pages are written.

## 4. Google Search Console (needs Jeff's Google account)

- [ ] Go to search.google.com/search-console, add a **Domain** property for `tci.land`.
- [ ] Verify it with the TXT record Google gives you, added at the DNS provider.
- [ ] Sitemaps → submit `https://www.tci.land/sitemap.xml`.
- [ ] URL inspection → `https://www.tci.land/` → Request indexing.
- [ ] Optional: Bing Webmaster Tools → "Import from Google Search Console".

## 5. Check after launch

- [ ] pagespeed.web.dev on the home page and one service page (Core Web Vitals).
- [ ] search.google.com/test/rich-results on the home page (schema markup).
- [ ] Paste the URL into a LinkedIn or Facebook post draft to check the share preview image.
- [ ] Send a test enquiry through the form.
