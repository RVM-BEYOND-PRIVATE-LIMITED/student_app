#!/usr/bin/env node
// Generates the Dart constants and the CSS variables from student.tokens.json.
// Run from the repository root: node packages/design-tokens/generate.mjs
import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const tokens = JSON.parse(readFileSync(join(here, 'student.tokens.json'), 'utf8'));
const themes = ['light', 'dark'];

/** "#AARRGGBB" or "#RRGGBB" as a Dart int literal. */
function argb(hex) {
  const value = hex.replace('#', '').toUpperCase();
  return value.length === 8 ? `0x${value}` : `0xFF${value}`;
}

/** CSS keeps #RRGGBB when opaque, #AARRGGBB becomes rgba(). */
function css(hex) {
  const value = hex.replace('#', '').toUpperCase();
  if (value.length !== 8) return `#${value}`;
  const a = parseInt(value.slice(0, 2), 16) / 255;
  const r = parseInt(value.slice(2, 4), 16);
  const g = parseInt(value.slice(4, 6), 16);
  const b = parseInt(value.slice(6, 8), 16);
  return `rgba(${r}, ${g}, ${b}, ${Number(a.toFixed(3))})`;
}

const roles = Object.keys(tokens.light).sort();
for (const theme of themes) {
  const missing = roles.filter((role) => !(role in tokens[theme]));
  if (missing.length) throw new Error(`${theme} is missing: ${missing.join(', ')}`);
}

// Radii and sizes (logical pixels, px on the web) and motion (whole
// milliseconds): `dimensions.<group>.<name>` becomes `<group><Name>` in Dart
// and `--student-<group>-<name>` in CSS. `motion.easing` is a cubic-bezier's
// four numbers.
const dimensionUnits = { radius: 'px', size: 'px', motion: 'ms' };
const dimensions = [];
let easing = null;
for (const [group, values] of Object.entries(tokens.dimensions ?? {})) {
  if (group.startsWith('$')) continue;
  const unit = dimensionUnits[group];
  if (!unit) throw new Error(`dimensions.${group}: not one of ${Object.keys(dimensionUnits).join(', ')}`);
  for (const [key, value] of Object.entries(values)) {
    if (key.startsWith('$')) continue;
    const where = `dimensions.${group}.${key}`;
    if (group === 'motion' && key === 'easing') {
      if (!Array.isArray(value) || value.length !== 4 || !value.every(Number.isFinite)) {
        throw new Error(`${where} must be four numbers`);
      }
      easing = value;
      continue;
    }
    if (!Number.isFinite(value) || value < 0) throw new Error(`${where} must be a number >= 0`);
    if (unit === 'ms' && !Number.isInteger(value)) throw new Error(`${where} must be whole milliseconds`);
    dimensions.push({ name: `${group}${key[0].toUpperCase()}${key.slice(1)}`, value, unit });
  }
}

/** A Dart double literal (18 -> 18.0), so `Radius.circular` takes it in a const. */
const dartDouble = (value) => (Number.isInteger(value) ? `${value}.0` : `${value}`);
const kebab = (name) => name.replace(/[A-Z]/g, (c) => `-${c.toLowerCase()}`);

const dartDimensions = [
  ...dimensions.map(({ name, value, unit }) =>
    `  static const ${name} = ${unit === 'ms' ? value : dartDouble(value)};`,
  ),
  ...(easing ? ['X1', 'Y1', 'X2', 'Y2'].map((part, i) => `  static const motionEasing${part} = ${dartDouble(easing[i])};`) : []),
];

const dart = `// GENERATED FILE — do not edit by hand.
// Source: packages/design-tokens/student.tokens.json
// Regenerate: node packages/design-tokens/generate.mjs
//
// ARGB integers, because this file is imported by the theme only; the
// StudentPalette turns them into Colours.
abstract final class StudentTokenValues {
${themes
  .map(
    (theme) => `  static const ${theme} = <String, int>{
${roles.map((role) => `    '${role}': ${argb(tokens[theme][role])},`).join('\n')}
  };`,
  )
  .join('\n\n')}
}
${
  dartDimensions.length
    ? `
// Radii and sizes in logical pixels, motion in whole milliseconds: the same
// in both themes. lib/theme/student_tokens.dart names them for the screens
// (StudentRadii, StudentSizes, StudentMotion).
abstract final class StudentDimensionValues {
${dartDimensions.join('\n')}
}
`
    : ''
}`;

const cssDimensions = [
  ...dimensions.map(({ name, value, unit }) => `  --student-${kebab(name)}: ${value}${unit};`),
  ...(easing ? [`  --student-motion-easing: cubic-bezier(${easing.join(', ')});`] : []),
];

const cssBody = (theme, indent = '') =>
  roles
    .map((role) => `${indent}--student-${role.replace(/[A-Z]/g, (c) => `-${c.toLowerCase()}`)}: ${css(tokens[theme][role])};`)
    .join('\n');

const stylesheet = `/* GENERATED FILE — do not edit by hand.
 * Source: packages/design-tokens/student.tokens.json
 * Regenerate: node packages/design-tokens/generate.mjs
 */
:root {
${cssBody('light', '  ')}
}

[data-theme='dark'] {
${cssBody('dark', '  ')}
}

@media (prefers-color-scheme: dark) {
  :root:not([data-theme='light']) {
${cssBody('dark', '    ')}
  }
}
${
  cssDimensions.length
    ? `
/* Radii, sizes and motion: the same in both themes. */
:root {
${cssDimensions.join('\n')}
}
`
    : ''
}`;

const dartPath = join(here, '..', '..', 'mobile', 'lib', 'theme', 'student_tokens.g.dart');
const cssPath = join(here, 'student.tokens.css');
writeFileSync(dartPath, dart);
writeFileSync(cssPath, stylesheet);
console.log(`wrote ${dartPath}`);
console.log(`wrote ${cssPath}`);
