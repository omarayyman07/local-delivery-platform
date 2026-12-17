# Design direction — "Cairo by night"

**Brief (from the team):** a dark, easy-on-the-eyes delivery app that people would actually use,
with lots of motion built on ShaderGradient (ruucm/shadergradient), Lenis smooth scrolling and GSAP.
Function never changes: every page calls the same Milestone 2 objects.

**Subject.** A neighbourhood delivery marketplace for Cairo zones (Maadi, Zamalek, New Cairo,
Heliopolis): restaurants, pharmacies, riders, receipts.

## Tokens
| Name | Value | Role |
|---|---|---|
| Night | `#0C0F22` | page background |
| Panel | `rgba(23, 28, 56, .78)` + blur | cards and tables over the living background |
| Raised | `#1F2548` | menu highlight, hover |
| Text / muted | `#EEF0FB` / `#8B92BA` | reading text / secondary |
| Amber | `#F5B13D` | main actions, current item, prices |
| Rose | `#FF6E9A` | favourites, "on the way" |
| Teal | `#3DD6B5` | success, delivered |
| Sky / violet | `#72AEFF` / `#9D8CFF` | assigned, info |
| Red | `#FF7A72` | errors, destructive |

ShaderGradient colours: night indigo `#20245A`, violet-rose `#8E3E8C`, amber `#F0A04B` (no grain);
the ambient background uses darker `#141842 / #45286F / #7E3A5E`, slower and at 50 % opacity.

## Type
- **Bricolage Grotesque** (variable) — headings, figures, prices, business names.
- **Figtree** (variable) — everything else; tabular figures for money.

## Motion (GSAP + Lenis + ShaderGradient)
- Living gradient: start page hero, login/registration art, the home-page bands, and a slow ambient
  layer behind every signed-in page.
- Lenis smooth scrolling everywhere; View Transitions between pages.
- Headlines rise line by line (SplitText); cards, rows, menu items and orders rise into place as they
  scroll in (ScrollTrigger.batch); bars grow; figures count up.
- The menu highlight slides to the link under the pointer; a soft light follows the pointer on panels;
  figures and doors tilt slightly; main buttons lean toward the pointer.
- Start page: the delivery route draws as you scroll, an endless marquee of zones and cuisines, parallax
  on the hero.
- A burst of confetti when an order is placed; toasts with a timer; buttons show a spinner while sending.
- Safety nets: content that has not revealed after 1.5 s is shown; numbers that have not finished counting
  after 2.5 s snap to their real value. Everything is off for people who ask for reduced motion.

## Practical choices
High contrast text, 40 px menu rows, large inputs, the checkout receipt kept as light paper so totals are
the easiest thing to read, statuses as a coloured dot plus a word, filters as text tabs.
