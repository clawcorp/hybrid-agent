# Hybrid Agent

**AWS Brain + Phone Hands Architecture**

Autonomous browser automation without CAPTCHA/proxy costs. AWS handles API calls and logic, phone handles browser tasks.

## Architecture

```
┌─────────────────┐         ┌─────────────────┐
│   AWS (Brain)   │◄───────►│  Phone (Hands)  │
│                 │         │                 │
│ • API calls     │         │ • Browser auth  │
│ • Data process  │         │ • CAPTCHA solve │
│ • Queue tasks   │         │ • OAuth flows   │
│ • Store results │         │ • Upload files  │
└─────────────────┘         └─────────────────┘
```

## Files

| File | Location | Purpose |
|------|----------|---------|
| `hybrid-agent.js` | AWS | Main coordination, task queue |
| `phone-executor.sh` | Phone | Browser task executor |
| `tasker-automation.sh` | Phone | Auto-poll daemon |

## Quick Start

### On AWS (OpenClaw)
```javascript
const { HybridAgent } = require('./hybrid-agent');
const agent = new HybridAgent();

// Queue browser task for phone
agent.queueTask('auth-x', 'browser-auth', {
  url: 'https://x.com/i/flow/login'
});

// Check results later
const results = agent.checkResults();
```

### On Phone (Termux)
```bash
# Install
cp phone-executor.sh termux-executor.sh
chmod +x termux-executor.sh

# Run manually
./termux-executor.sh

# Or setup Tasker automation
# Add tasker-automation.sh to Tasker cron
```

## Task Types

### AWS-Executed (No phone needed)
- `api-call` — HTTP requests
- `data-process` — Local computation
- `generate-content` — AI generation

### Phone-Executed (Browser required)
- `browser-auth` — OAuth login
- `captcha-solve` — Manual CAPTCHA
- `browser-action` — Click/form fill
- `scrape-dynamic` — JS-rendered content
- `upload-file` — File uploads

## Workflow

1. AWS creates task → saves to `hybrid-queue/`
2. Phone polls → detects task
3. Phone executes → saves to `hybrid-results/`
4. AWS reads result → continues

## Cost: $0

- No CAPTCHA service fees
- No residential proxies
- Uses devices you already own

## Limitations

- Phone must be online
- Browser tasks have latency (5-60s)
- Requires manual CAPTCHA input (for now)

## Future

- Auto-CAPTCHA via on-device ML
- P2P sync without internet
- Distributed phone clusters
