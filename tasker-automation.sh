#!/bin/bash
# Tasker automation: Auto-poll queue every 5 minutes
# Install in Termux, run via Tasker task

QUEUE_URL="https://your-aws-instance/hybrid-queue"
RESULTS_URL="https://your-aws-instance/hybrid-results"
API_KEY="your-api-key"

echo "Checking for hybrid tasks..."

# Download tasks from AWS
curl -s -H "X-API-Key: $API_KEY" "$QUEUE_URL" > /sdcard/pending-tasks.json

# Process each task
jq -c '.[]' /sdcard/pending-tasks.json 2>/dev/null | while read task; do
    task_id=$(echo "$task" | jq -r '.id')
    task_type=$(echo "$task" | jq -r '.type')
    
    # Execute on phone
    case "$task_type" in
        "notification")
            termux-notification --title "Hybrid Task" --content "Task ready"
            result='{"status":"completed"}'
            ;;
            
        *)
            # Other tasks handled manually or via browser
            result='{"status":"pending","note":"Manual completion needed"}'
            ;;
    esac
    
    # Upload result
    curl -s -X POST \
        -H "X-API-Key: $API_KEY" \
        -H "Content-Type: application/json" \
        "$RESULTS_URL" \
        -d "{\"taskId\":\"$task_id\",\"result\":$result}"
done

echo "Done"
