#!/bin/bash
# Phone-side task executor for hybrid agent
# Run on Termux with Tasker integration

QUEUE_DIR="/sdcard/hybrid-queue"
RESULTS_DIR="/sdcard/hybrid-results"
mkdir -p "$QUEUE_DIR" "$RESULTS_DIR"

echo "=== Phone Executor ==="
echo "Checking for tasks from AWS..."

for task_file in "$QUEUE_DIR"/*.json; do
    [ -f "$task_file" ] || continue
    
    task_id=$(basename "$task_file" .json)
    task_type=$(jq -r '.type' "$task_file")
    payload=$(jq -r '.payload' "$task_file")
    
    echo "[$task_id] Executing: $task_type"
    
    # Execute based on task type
    case "$task_type" in
        "browser-auth")
            # Open browser for OAuth
            url=$(echo "$payload" | jq -r '.url')
            notification="Authenticate to $url"
            termux-notification --title "Hybrid Task" --content "$notification"
            termux-open "$url"
            
            # Wait for auth completion (manual step)
            read -p "Press Enter after auth complete..."
            
            # Extract token via clipboard or file
            token=$(termux-clipboard-get 2>/dev/null || echo "manual-complete")
            
            result='{"status":"completed","taskId":"'$task_id'","result":{"token":"'$token'"}}'
            ;;
            
        "captcha-solve")
            # Notify user
            notification="Solve CAPTCHA at $(echo $payload | jq -r '.url')"
            termux-notification --title "Hybrid Task" --content "$notification"
            
            termux-open "$(echo $payload | jq -r '.url')"
            
            read -p "Enter CAPTCHA solution: " solution
            
            result='{"status":"completed","taskId":"'$task_id'","result":{"solution":"'$solution'"}}'
            ;;
            
        "browser-action")
            # Generic browser automation
            action=$(echo "$payload" | jq -r '.action')
            url=$(echo "$payload" | jq -r '.url')
            
            termux-open "$url"
            
            read -p "Action '$action' complete? (y/n): " confirm
            
            result='{"status":"completed","taskId":"'$task_id'","result":{"confirmed":"'$confirm'"}}'
            ;;
            
        *)
            result='{"status":"unknown","taskId":"'$task_id'","error":"Unknown task type"}'
            ;;
    esac
    
    # Save result
    echo "$result" > "$RESULTS_DIR/$task_id.json"
    
    # Archive task
    mv "$task_file" "$QUEUE_DIR/archive/"
    
    echo "[$task_id] Done"
done

# Sync results back to AWS
rsync -av "$RESULTS_DIR/" ec2-user@aws-instance:~/hybrid-results/ 2>/dev/null || \
echo "Manual sync needed: $RESULTS_DIR"

echo "=== No more pending tasks ==="
