# Adding an organization or website

Use this checklist whenever a website or organization is offered for the directory. The constraints live in `.cursor/rules/directory-entries.mdc`, `.cursor/rules/card-guidelines.mdc`, and `.cursor/rules/audit-log.mdc`. This file is the order of the work.

List the steps being checked as you go.

## 1. Already on the site

- [ ] Search `index.html` and `scripts/` for the URL, the Hebrew name, the English name, and the parent organization.
- [ ] If a card already exists, stop and say so. One organization is one card. Do not open a second card for another condition, branch, or program of the same organization.
- [ ] Note nearby cards that could be mistaken for this one, so the new card is not a duplicate under another name.

## 2. Read the organization's own site

Read the pages that decide the card: home, about, services, FAQ, contact, first meeting, terms, privacy, accessibility, and the sitemap. Open an English page when one exists. Do not take the wording from a third-party directory.

Record only what the site publishes:

- [ ] The name, as the organization writes it. A Latin name stays Latin in Hebrew.
- [ ] The kind of care: psychiatric treatment (assessment and medication), psychotherapy, or both.
- [ ] How you meet: at the clinic, on Zoom, or both. Set `meeting` to `in_person`, `online`, or `both`. Leave it empty when the site does not say.
- [ ] Who it is for. An edge case, such as a younger age with a parent's consent, goes at the end of הערות.
- [ ] The place: city, town, or region. A street, building, or floor is not אזור.
- [ ] The street, when one site is published. Several branches need a pin each, and only where a street is published.
- [ ] Who pays. A session price stays behind a מחירון link.
- [ ] Conditions for במה מטפלים, and approaches for גישות.
- [ ] Phones, WhatsApp, email, Telegram, and the website, as published for visitors. A number that appears only in the terms, or only for callers outside Israel, stays off the card unless asked.
- [ ] The founding year, when it is published. The year alone.
- [ ] What stays off the card: opening hours, a disclaimer that this is not a crisis line, staff names, and a service the card is not about.

## 3. Propose the card before writing it

- [ ] Choose the next unused `row`. The highest existing row is the one to beat.
- [ ] Choose the sections. A card in two sections is one object: a `const` before `DATA`, and that name in `LITERAL_NAMES` in `scripts/lib/extract_data.js`, before `DATA`.
- [ ] Write the description as two plain sentences: the kind of care, then how you meet.
- [ ] Keep אזור as a place only. Face-to-face and Zoom belong in the description and in `meeting`.
- [ ] Contact buttons do not print the number or the address. `phoneShowNumber` is `false`. `emailShowAddress` is `false`. A phone needs a label such as טלפון, which is not printed. One phone is the icon alone. More than one phone is one טלפון button that opens the list.
- [ ] English keeps a Hebrew name in Hebrew when the organization has no English name. Translate the rest of the card.
- [ ] Propose the audit entry and wait: `title`, `description`, `area` (`cards`), `happened_at`, the card row, and the `card_key`. Write the wording the owner would use later. No file names.

Do not write the card, the migration, or the audit insert until the proposed card and the audit wording are approved.

## 4. Write the card

- [ ] Add the card to `DATA` in `index.html`. Do not edit the text of an existing card there.
- [ ] Add a pin to `ENTRY_LOCATIONS` when a street is published. No street, no pin.
- [ ] Set `LAST_UPDATED` to today's date as `DD.MM.YYYY`.
- [ ] Add a numbered migration under `scripts/`. Use the next unused number. The migration inserts `directory_entries`, `directory_card_edits` (`card_key` is `` `${row}|||${svc}` ``, `ON CONFLICT DO NOTHING`, `public_edited_at` null), the English translation, eligibility, indicators, the pin in `directory_entry_locations`, and the approved audit insert.
- [ ] Eligibility starts as any or empty. Set age, sex, diagnoses, and place only from what the site publishes. Internal notes record the pages read, a contact that stayed off the card, the pin source, and what stayed off.
- [ ] Indicators use the codes in `scripts/vocabularies.json`: what the card offers, who pays, how you get in, and the ownership.
- [ ] Register the migration at the top of `scripts/database_updates_master.sql` as `[ ]`. Never mark it `[x]`.

Do not edit or regenerate `directory_entries_insert.sql`. Do not run `generate_directory_entries_sql.js` unless asked to rebuild the full snapshot. Do not re-run `scripts/seed_directory_card_edits.js`.

## 5. Check the card

- [ ] Load the catalog and confirm the new row is in each section it belongs to.
- [ ] Open the card. Confirm the phone, WhatsApp, and email buttons work, and that none of them prints the number or the address on the closed button.
- [ ] Confirm the pin, when there is one, and that a card with no published street has no map.
- [ ] Search for the organization's name, and for a condition named on the card.
- [ ] Confirm the footer date.

Share links use the numeric row in `?entry=`. Do not put Hebrew in the URL.
