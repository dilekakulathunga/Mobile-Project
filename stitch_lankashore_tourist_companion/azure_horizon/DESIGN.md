---
name: Azure Horizon
colors:
  surface: '#f7f9fb'
  surface-dim: '#d8dadc'
  surface-bright: '#f7f9fb'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#f2f4f6'
  surface-container: '#eceef0'
  surface-container-high: '#e6e8ea'
  surface-container-highest: '#e0e3e5'
  on-surface: '#191c1e'
  on-surface-variant: '#404850'
  inverse-surface: '#2d3133'
  inverse-on-surface: '#eff1f3'
  outline: '#707881'
  outline-variant: '#bfc7d1'
  surface-tint: '#006399'
  primary: '#005d90'
  on-primary: '#ffffff'
  primary-container: '#0077b6'
  on-primary-container: '#f3f7ff'
  inverse-primary: '#94ccff'
  secondary: '#00677d'
  on-secondary: '#ffffff'
  secondary-container: '#50d9fe'
  on-secondary-container: '#005c70'
  tertiary: '#65583f'
  on-tertiary: '#ffffff'
  tertiary-container: '#7e7056'
  on-tertiary-container: '#fff6ed'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#cde5ff'
  primary-fixed-dim: '#94ccff'
  on-primary-fixed: '#001d32'
  on-primary-fixed-variant: '#004b74'
  secondary-fixed: '#b3ebff'
  secondary-fixed-dim: '#4cd6fb'
  on-secondary-fixed: '#001f27'
  on-secondary-fixed-variant: '#004e5f'
  tertiary-fixed: '#f3e0c0'
  tertiary-fixed-dim: '#d6c4a6'
  on-tertiary-fixed: '#231a07'
  on-tertiary-fixed-variant: '#51452e'
  background: '#f7f9fb'
  on-background: '#191c1e'
  surface-variant: '#e0e3e5'
typography:
  display:
    fontFamily: Montserrat
    fontSize: 40px
    fontWeight: '700'
    lineHeight: 48px
    letterSpacing: -0.02em
  headline-lg:
    fontFamily: Montserrat
    fontSize: 28px
    fontWeight: '700'
    lineHeight: 34px
  headline-lg-mobile:
    fontFamily: Montserrat
    fontSize: 24px
    fontWeight: '700'
    lineHeight: 30px
  headline-md:
    fontFamily: Montserrat
    fontSize: 20px
    fontWeight: '600'
    lineHeight: 26px
  body-lg:
    fontFamily: Montserrat
    fontSize: 18px
    fontWeight: '400'
    lineHeight: 28px
  body-md:
    fontFamily: Montserrat
    fontSize: 16px
    fontWeight: '400'
    lineHeight: 24px
  label-md:
    fontFamily: Montserrat
    fontSize: 14px
    fontWeight: '600'
    lineHeight: 20px
    letterSpacing: 0.05em
  label-sm:
    fontFamily: Montserrat
    fontSize: 12px
    fontWeight: '500'
    lineHeight: 16px
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  container-margin: 20px
  gutter: 16px
  section-gap: 32px
  stack-sm: 8px
  stack-md: 16px
  stack-lg: 24px
---

## Brand & Style

This design system is crafted for the high-end traveler exploring the coastal beauty of Sri Lanka. The brand personality is **serene, expert, and refreshing**. It balances the reliability of a high-end concierge service with the effortless relaxation of a luxury tropical getaway.

The visual style is a hybrid of **Minimalism** and **Glassmorphism**. It utilizes expansive white space to denote premium quality, paired with soft, translucent layers that mimic the clarity of coastal waters. The interface remains intentionally unrefined in its complexity but highly polished in its execution, ensuring international tourists feel both welcomed and guided.

**Emotional Response:**
- **Serenity:** Through a cool, aquatic color palette and soft edges.
- **Clarity:** Through generous whitespace and a rigorous typographic hierarchy.
- **Sun-kissed Vitality:** Through strategic use of warm coral accents.

## Colors

The palette is derived from the Sri Lankan coastline. 
- **Ocean Blue (#0077B6):** Used for primary branding, active states, and authoritative information.
- **Turquoise (#00B4D8):** Used for secondary interactions, icons, and subtle background gradients.
- **Sandy Beige (#F4E1C1):** A grounding neutral used for section backgrounds and soft dividers to provide warmth.
- **Coral (#FF7F50):** The high-contrast action color. Reserved strictly for primary Call-to-Actions (CTAs) to ensure they "pop" against the cool blues.
- **White (#FFFFFF):** The dominant background color to maintain a "clean" and "breathable" aesthetic.

## Typography

The design system uses **Montserrat** exclusively to ensure a modern, geometric, and highly readable experience for international travelers. 

- **Headlines:** Use Bold (700) weights with slightly tighter letter spacing to create a strong visual anchor.
- **Body Text:** Use Regular (400) weight for maximum legibility. Line heights are generous (1.5x) to prevent eye fatigue during long reading sessions about local destinations.
- **Labels:** Use SemiBold (600) or Medium (500) weights in uppercase for small metadata to differentiate from body prose.
- **Mobile Scaling:** Headlines scale down by roughly 15% on mobile devices to preserve screen real estate while maintaining hierarchy.

## Layout & Spacing

This design system follows a **fluid-width layout** for mobile, centered around a 4-column grid with 20px outer margins. 

- **Spacing Rhythm:** Based on an 8px base unit. 
- **Content Stacking:** Components within a card use 8px (sm) or 16px (md) spacing. Major UI sections are separated by 32px (lg) to create the "vacation" vibe of openness and luxury.
- **Wave Patterns:** Background elements should feature subtle, low-opacity (#00B4D8 at 5-10% opacity) vector wave patterns at the transition between the header and the body content to reinforce the coastal theme.

## Elevation & Depth

To achieve a "tropical and light" feeling, the design system avoids heavy, dark shadows.

- **Soft Depth:** Uses "Ambient Shadows"—extremely diffused shadows with a large blur radius (20px-40px) and low opacity (5-10%). These shadows use a slight blue tint (`rgba(0, 119, 182, 0.08)`) instead of pure black to keep the UI looking "airy."
- **Tonal Layering:** Cards are primarily White (#FFFFFF) placed on a Sandy Beige (#F4E1C1) or ultra-light Blue background.
- **Glassmorphism:** Navigation bars and sticky headers use a background blur effect (20px) with 80% opacity white, allowing the tropical background colors to peak through as the user scrolls.

## Shapes

The shape language is dominated by **large, friendly radii** to evoke a sense of comfort and approachability.

- **Standard Elements:** Buttons and small input fields use a **16px** (rounded-lg) radius.
- **Content Containers:** Large feature cards and modals use a **24px** (rounded-xl) radius.
- **Icons:** Should follow a "Soft" aesthetic—avoid sharp corners in iconography; use rounded caps and joins.

## Components

- **Primary Buttons:** Styled in **Coral (#FF7F50)** with White text. They feature a subtle 16px rounded corner and a soft coral-tinted shadow for a "squishy," tactile feel.
- **Secondary Buttons:** Ghost style with an Ocean Blue border and text, or a solid Turquoise background for lower-tier actions.
- **Cards:** White backgrounds with 24px corner radius and ambient blue-tinted shadows. Images within cards should always have a top-rounded radius matching the container.
- **Chips/Tags:** Used for beach categories (e.g., "Surfing," "Family Friendly"). These use a light Turquoise tint with darker blue text and a pill-shape (32px radius).
- **Inputs:** Clean white fields with a 1px Sandy Beige border. On focus, the border transitions to Ocean Blue with a subtle glow.
- **Bottom Navigation:** Uses the Glassmorphic style (frosted glass) with a top-border "wave" detail to distinguish the active tab.
- **Progressive Disclosure:** Use "Accordion" style lists for travel itineraries to keep the UI clean and uncluttered.