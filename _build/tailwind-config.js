// Tailwind theme. Read by _build/build-css.ps1 when it generates assets/tailwind.css.
tailwind.config = {
  theme: {
    extend: {
      fontFamily: {
        // Body: Tahoma (Verdana is its wider sibling where Tahoma isn't installed, e.g. iOS).
        // Headings: Georgia, Matthew Carter's screen serif designed alongside Tahoma.
        sans: ['Tahoma', 'Verdana', '"DejaVu Sans"', 'sans-serif'],
        serif: ['Georgia', '"Times New Roman"', 'serif'],
        mono: ['"IBM Plex Mono"', 'ui-monospace', 'monospace'],
      },
      colors: {
        ink: '#24221b',
        body: '#47443a',
        mute: '#9a968a',
        rule: '#e3e0d6',
        paper: '#f7f6f2',
        // Contrast bands: a deep forest-black "chapter" colour, warm sand, and brass for each
        forest: '#1d2018',
        sand: '#ebe5d2',
        brass: '#928c6b',
        gilt: '#cdbf8c', // brass that reads on the dark forest background
        'on-dark': '#c9c5b5', // body text on forest
        'mute-dark': '#a29d88', // labels on forest
      },
      fontSize: {
        hero: ['clamp(2.25rem, 3.5vw, 4.5rem)', { lineHeight: '1.1', letterSpacing: '-0.02em' }],
        display: ['clamp(1.75rem, 2.9vw, 3.75rem)', { lineHeight: '1.12', letterSpacing: '-0.015em' }],
        stat: ['clamp(2.75rem, 6vw, 7.5rem)', { lineHeight: '1', letterSpacing: '-0.03em' }],
        quote: ['clamp(1.25rem, 1.9vw, 2.375rem)', { lineHeight: '1.4' }],
        gloss: ['clamp(1.125rem, 1.8vw, 2.25rem)', { lineHeight: '1.3' }],
        lede: ['clamp(1.0625rem, 1.3vw, 1.625rem)', { lineHeight: '1.5' }],
        card: ['clamp(1rem, 1.45vw, 1.75rem)', { lineHeight: '1.45' }],
        'card-lg': ['clamp(1.125rem, 1.75vw, 2.125rem)', { lineHeight: '1.45' }],
        foot: ['clamp(1.25rem, 2vw, 2.5rem)', { lineHeight: '1.45' }],
        meta: ['clamp(0.875rem, 1.25vw, 1.5rem)', { lineHeight: '1.75' }],
      },
    },
  },
};
