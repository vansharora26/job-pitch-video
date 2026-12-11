# Playbook: what worked, what broke, how to ship

## Concepts that landed

Each concept is built from the company's own product, not a generic template. The files are in `examples/`.

| Company / role | Concept | Example file |
|---|---|---|
| **Blinkit** (quick commerce) | **"A program manager in 10 minutes."** You search for the candidate in the app, add them to the cart and track the order. Each delivery stage is a stat slam, and it ends on Delivered ★★★★★ and a receipt with a READY TO JOIN stamp. Its "one more thing" is the festive-season warehouse crunch, sourced from news. | `blinkit-order-tracking.html` |
| **Swiggy** (business planning & campaigns) | A campaign-planner board with one chapter per JD line (a Gantt chart, a team hub, a funnel, a checklist). | `swiggy-campaign-planner.html` |
| **Pocket FM** (audio series, growth) | The application as a 4-episode audio series. Each episode is a JD value, ends on a cliffhanger and has a 🪙 "Unlock next episode" tap. The bonus episode covers the writer's journey (250k+ writers, sourced from TechCrunch), and the closing line is "Season 2: coming soon, unlock with one conversation". | `pocketfm-audio-series.html` |
| **E2M** (Chief of Staff) | **"The Daily Brief."** It opens on a notification overload, then shows a CEO's morning email: "4 things done. 1 needs you." Four DONE ✓ items follow, then a Week 1 automation flow for NDAs and approvals, then "Hire a Chief of Staff who ships? [Approve]" with an APPROVED stamp. | `e2m-daily-brief.html` |
| **Flipkart Minutes** (ops program manager) | **A control tower and a dark-store floor walk.** The KPIs the JD names go red and the system assigns the candidate. The camera then moves through an isometric (3D-style) dark store, Storage → Picking → Packing → Dispatch, with one strength per station, while a 📦 order travels the route and a 10:00 order countdown runs. A late-order root-cause section follows, and it ends with the KPIs turning green and the countdown reading "delivered ✓". | `flipkart-minutes-darkstore.html` |

**Pattern:** take the company's core user moment (ordering, listening, the CEO's inbox, the warehouse floor) and make the candidate the thing being delivered.

## Rules learned from feedback

- **Shorter text, slower pacing.** The first cut of one video was too dense to read. The fix:
  - Cut each card to one line.
  - Give each section about 6.5–7 seconds.
  - Make the main text 24px or larger.
  - Drop the JD quotes from the cards.

  When in doubt, delete words.
- **"Make it much better"** meant a richer concept and more motion (a camera moving through a 3D-style scene, objects travelling, a persistent countdown), not more text.
- **A problem-solver section makes the case strong.** It needs one real, sourced fact and a 3-step plan, each step mapped to past proof ("like my 15+ surveys at my last job").
- **Never fabricate.**
  - Every stat comes from the resume.
  - Company facts carry an on-screen source.
  - Made-up examples (sample complaints, cause names, chart shapes) are labelled *illustrative*, and you tell the user which they are.
- **Don't build the concept on a skill the user only wants listed.** If the user says "add SQL to the skills", show it as a skill chip and on the name card. Don't build the whole video around it unless they ask.
- **Avoid impersonation.**
  - Use brand colours and a general product feel only.
  - Add the line "An independent application · not affiliated with X" on screen and on the page.

## Bugs we hit (check for these)

| Bug | Symptom | Fix |
|---|---|---|
| **CSS class collision** | Stat boxes render empty. A `.st` class meant for SQL syntax colouring made the stat text yellow on yellow. | Give classes for one-off purposes unique names. |
| **Duplicate `id`** | The floor-plan card (`#card`) shared an id with the finale's name card, so both broke. | Use unique ids per section. |
| **Negative local time** | A crash at the start of the render: `'.'.repeat(negative)` and modulo on negative time. | Wrap expressions in `Math.max(0, lt)`. |
| **Cursor click target** | The animated cursor clicked "Later" instead of "Approve". | Check the click frame on the contact sheet. |
| **Text splicing** | Edits that cut code across lines broke the page JS (`render is not defined`). | Run `render.mjs`, which reports page errors. |

## Timing and sound

- Use a 1280×720 page rendered at 1.5× scale, which gives 1920×1080 frames at 30 fps.
- The soundtrack is 120 BPM: 4 beats = 2 seconds, 1 bar = 2 seconds.
- Put section cuts on even seconds so they land on the beat.
- Use `minor` mood for drama or story concepts and `major` for upbeat ones.
- If you change the timeline, shift the cues too. The simplest way is to remap old times to new ones.

## Publishing to Netlify

Do this only when the user asks. Folder layout: `index.html` plus the `.mp4`.

```bash
npx -y netlify-cli@17 api createSite --data '{"body":{"name":"<name>-<company>"}}'
npx -y netlify-cli@17 api updateSite --data '{"site_id":"<id>","body":{"sso_login":false}}'
npx -y netlify-cli@17 deploy --prod --dir . --site <id>
curl -sI https://<name>-<company>.netlify.app/ | head -1        # expect 200
```

- **Use `api createSite`**, not `sites:create`. The latter hangs on an interactive prompt.
- **Turn off `sso_login`.** New sites can default to `sso_login: true`, which makes visitors see a 401 login wall.
- **Avoid brand names in the site name.** Some, such as `flipkart`, are rejected with an unhelpful `422 Unprocessable Entity` (the actual error is `subdomain is not valid`). Use a neutral name like `<name>-minutes`.
- **Never print or commit the Netlify token.**
