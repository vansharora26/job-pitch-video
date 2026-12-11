# job-pitch-video: a Claude Code skill

This skill turns a job description and your resume into a roughly one-minute animated pitch video, themed on the hiring company's product. It can also host the video at a link you can send.

## Install

1. Clone it into your skills folder: `git clone https://github.com/vansharora26/job-pitch-video ~/.claude/skills/job-pitch-video`
2. Install the render tools (first time only):
   ```bash
   cd ~/.claude/skills/job-pitch-video/scripts
   npm install && npx playwright install chromium
   ```
3. Optional: install ffmpeg (`brew install ffmpeg`). It isn't required on macOS.

## Use

In Claude Code, paste a JD and say *"make a pitch video for this role"*, along with your resume. Claude will do the following:
1. Pick a concept based on the company's product.
2. Build the video from your real numbers.
3. Check frames and render it.
4. Publish it to Netlify if you ask.

## Requirements and caveats

- **Software:** Node 18+. The generated music needs macOS; on Windows or Linux, bring your own music file.
- **Publishing:** you'll need your own Netlify login (`npx netlify-cli login`) for the hosting step.
- **Example files:** the pages in `examples/` use a fictional candidate (Alex at Acme Motors) for reference only. Replace every fact and number with your own.
