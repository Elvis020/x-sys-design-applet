# iOS Shortcut Setup

This gives you Phase 1 mobile capture without waiting for a Share Extension.

## What it does

From the iPhone X app:

1. Tap `Share`
2. Run a Shortcut
3. Send the post URL and optional text/note to your backend
4. The backend saves it and starts processing immediately

## Backend endpoint

- Method: `POST`
- URL: `http://YOUR-MACHINE-IP:8000/capture/shortcut`
- Content type: `Form`

Fields:

- `source_url`
- `raw_text`
- `user_note`

You only need `source_url` or `raw_text`.

## Shortcut recipe

Create a Shortcut called `Save To X Learning Loop`.

Actions:

1. `Receive`:
   - Accepts `URLs` and `Text`
   - Show in Share Sheet: `On`

2. `Get Details of Shortcut Input`
   - If input is a URL, use it as `source_url`

3. Optional:
   - `Ask for Input`
   - Prompt: `Add note (optional)`
   - Save as `user_note`

4. `Get Contents of URL`
   - Method: `POST`
   - URL: `http://YOUR-MACHINE-IP:8000/capture/shortcut`
   - Request Body: `Form`
   - Form fields:
     - `source_url` = `Shortcut Input`
     - `user_note` = optional note

5. `Show Notification`
   - Title: `Saved`
   - Body: `Sent to X Learning Loop`

## Important note

Your phone must be able to reach your machine on the same network.

For local testing:

- find your Mac IP with:

```bash
ipconfig getifaddr en0
```

- then use:

```text
http://YOUR-IP:8000/capture/shortcut
```

If `en0` is empty, try `en1`.
