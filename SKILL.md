---
name: job-pitch-video
description: Turn a job description plus the candidate's resume into a ~55-second animated pitch video (1080p MP4 with a generated soundtrack and sound effects) themed on the hiring company's own product, then optionally host it on a shareable Netlify page. Use when someone wants a video application, video portfolio, video cover letter or "pitch video" for a specific role, or pastes a JD and asks to "make one for this role".
---

# Job pitch video

The output is a short motion-graphics video built as an HTML "studio" page. A script renders it frame by frame with Playwright, encodes it to MP4 and adds a soundtrack synthesised in code, so there are no stock assets or copyrighted music. Every video follows one shape:

| Time | Section | Purpose |
|---|---|---|
| 0–4s | **Cold open** | A hook in the company's world, then the candidate's name |
| 4–32s | **4 proof cards** | One per JD value or responsibility, each with one real stat from the resume |
| 32–42s | **"One more thing"** | A real company problem and a 3-step plan, each step tied to past proof. This is the part recruiters remember. |
| 42–50s | **Finale** | A call to action and the name card |

Read `references/playbook.md` before designing. It holds the concepts that worked, the rules learned the hard way, and the publishing steps.

## Workflow

1. **Gather inputs.** You need three things:
   - The JD.
   - The candidate's resume or portfolio. Ask for it if it's missing.
   - Their real numbers.

   **Never invent metrics.** If a JD value has no matching proof, pick a different value rather than make one up.

2. **Pick a concept from the company's own product.** Examples:
   - An order-tracking flow for a delivery app.
   - Episodes with coin unlocks for an audio app.
   - A CEO morning brief for a Chief of Staff role.
   - A dark-store floor walk for a quick-commerce ops role.

   See the concept table in the playbook. Use only the company's colours and general UI feel. **No logos, no copied screens, no impersonation.** Always add the line "An independent application · not affiliated with X".

3. **Find one real, sourced company problem** for the "one more thing" section. Use web search for this.
   - Cite the source on screen and in your reply.
   - Frame it as "a problem I'd take on", not as criticism.
   - Any chart you invent must carry the label **illustrative**.

4. **Build the studio.** Copy `template/studio.html` and edit only the `CONFIG` block, for colours and copy. For a richer concept, adapt one of the finished pages in `examples/`; each defines `window.render(t)`.
   - **Keep text short and pacing slow.** That means one line of proof per card, about 7 seconds per card, and stat text of 24px or more. Long sentences don't get read.
   - The contract is that `render(t)` is a pure function of time: no timers, no CSS transitions, no randomness without a seed.

5. **Check before rendering the full video.**

   ```bash
   cd <skill>/scripts && npm install && npx playwright install chromium   # first time only
   node render.mjs studio.html /tmp/chk 50 30,120,300,500,700,900,1100,1300,1450
   node sheet.mjs /tmp/chk /tmp/sheet.png 4 600
   ```

   Open the sheet image. Look for these problems:
   - empty boxes, which usually mean the text colour matches the background
   - clipped labels
   - a cursor clicking the wrong button
   - overlaps
   - blank frames between sections

   `render.mjs` exits with an error if the page throws.

6. **Write the sound cues.** Copy `template/cues.json` and set each time to match the moment on screen. The available sounds are:

   | Sound | Typical use |
   |---|---|
   | `kick` | slam text |
   | `hit` | title card |
   | `ding` | each new card |
   | `tap` | button press |
   | `typing` | text typing (takes a `dur` setting) |
   | `rise` | progress filling (takes `n` and `gap` settings) |
   | `alarm` | a problem appearing |
   | `chime` | success |
   | `coin` | a coin or unlock moment |
   | `stamp` | a stamp landing |
   | `ping` | a notification |
   | `crash` | cymbal accent |
   | `swell` | a build-up into the next section |
   | `boom` | the outro impact |

   The music drops at `dropSec` and switches to its outro at `outroSec`.

7. **Build the video.**

   ```bash
   scripts/build.sh studio.html <totalSec> <outroSec> <dropSec> major|minor cues.json out.mp4 [own-music.mp3]
   ```

   - It uses ffmpeg if installed. Otherwise it uses the macOS built-ins (AVFoundation through Swift).
   - The generated soundtrack needs macOS. On other systems, pass a music file the user owns. Never download copyrighted music.
   - A 55-second video takes about 4 minutes. Run it in the background.

8. **Report back.** Give the user:
   - a short table of what happens on screen at each time
   - which items are illustrative or need their check
   - the sources used

   Offer to publish. Publish only when the user asks.

9. **Publish (only on request).** Follow the Netlify steps in `references/playbook.md`. The page is a minimal `index.html` with the `<video>` and a one-line title.
