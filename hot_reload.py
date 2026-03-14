#!/usr/bin/env python3
import subprocess
import time

# The flutter run process should be listening for keyboard input
# Send 'r' to trigger hot reload
process = subprocess.Popen(['powershell'], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
time.sleep(0.5)
process.stdin.write('r\n')
process.stdin.flush()
time.sleep(2)
process.terminate()
