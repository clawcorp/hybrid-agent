#!/usr/bin/env node
// Hybrid Agent: AWS brain + phone hands
// Commands: Send tasks to phone, phone executes, reports back

const fs = require('fs');
const path = require('path');

const QUEUE_DIR = path.join(__dirname, 'hybrid-queue');
const RESULTS_DIR = path.join(__dirname, 'hybrid-results');

// Ensure directories exist
if (!fs.existsSync(QUEUE_DIR)) fs.mkdirSync(QUEUE_DIR, { recursive: true });
if (!fs.existsSync(RESULTS_DIR)) fs.mkdirSync(RESULTS_DIR, { recursive: true });

class HybridAgent {
  // Queue task for phone execution
  queueTask(taskId, taskType, payload) {
    const task = {
      id: taskId,
      type: taskType,
      payload: payload,
      queued: new Date().toISOString(),
      status: 'pending'
    };
    
    fs.writeFileSync(
      path.join(QUEUE_DIR, `${taskId}.json`),
      JSON.stringify(task, null, 2)
    );
    
    console.log(`[HYBRID] Task ${taskId} queued for phone: ${taskType}`);
    return taskId;
  }
  
  // Check for completed results from phone
  checkResults() {
    const files = fs.readdirSync(RESULTS_DIR).filter(f => f.endsWith('.json'));
    const results = [];
    
    for (const file of files) {
      const result = JSON.parse(fs.readFileSync(path.join(RESULTS_DIR, file), 'utf8'));
      results.push(result);
      // Archive after reading
      fs.renameSync(
        path.join(RESULTS_DIR, file),
        path.join(RESULTS_DIR, 'archive', file)
      );
    }
    
    return results;
  }
  
  // Execute API-only tasks locally (AWS)
  async executeLocal(taskType, payload) {
    switch (taskType) {
      case 'api-call':
        return this.apiCall(payload);
      case 'data-process':
        return this.processData(payload);
      case 'generate-content':
        return this.generateContent(payload);
      default:
        // Unknown task - queue for phone
        return this.queueTask(`task-${Date.now()}`, taskType, payload);
    }
  }
  
  async apiCall(payload) {
    // HTTP requests to APIs
    const response = await fetch(payload.url, {
      method: payload.method || 'GET',
      headers: payload.headers || {},
      body: payload.body ? JSON.stringify(payload.body) : undefined
    });
    return response.json();
  }
  
  processData(payload) {
    // Local data processing
    return { processed: true, data: payload };
  }
  
  generateContent(payload) {
    // Content generation via local AI
    return { generated: true, content: payload };
  }
}

// Task templates for phone execution (browser-based)
const PHONE_TASKS = {
  'browser-auth': 'Authenticate to {service} using OAuth flow',
  'captcha-solve': 'Solve CAPTCHA at {url}, return solution',
  'browser-action': 'Execute {action} on {url}, return result',
  'scrape-dynamic': 'Scrape {url} including JavaScript-rendered content',
  'upload-file': 'Upload {file} to {service} via browser'
};

module.exports = { HybridAgent, PHONE_TASKS };

// CLI
if (require.main === module) {
  const agent = new HybridAgent();
  
  // Check for results
  const results = agent.checkResults();
  if (results.length > 0) {
    console.log(`[HYBRID] ${results.length} results from phone:`);
    results.forEach(r => console.log(`  - ${r.id}: ${r.status}`));
  }
  
  // Show pending tasks
  const pending = fs.readdirSync(QUEUE_DIR).filter(f => f.endsWith('.json'));
  if (pending.length > 0) {
    console.log(`[HYBRID] ${pending.length} tasks waiting for phone`);
  }
}
