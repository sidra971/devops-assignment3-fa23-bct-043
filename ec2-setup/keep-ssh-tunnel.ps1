# Keeps an SSH tunnel to the EC2 Jenkins host open (restarts automatically).
#   localhost:8080 -> Jenkins, localhost:5050 -> app (5000), localhost:8025 -> Mailpit UI
$key = "C:\Users\T14\Downloads\StudentManagement-Key.pem"
while ($true) {
    & "C:\Program Files\Git\usr\bin\ssh.exe" -N -o ExitOnForwardFailure=yes -o ServerAliveInterval=30 -o BatchMode=yes -i $key `
        -L 8080:127.0.0.1:8080 -L 5050:127.0.0.1:5000 -L 8025:127.0.0.1:8025 ec2-user@52.65.47.15
    Start-Sleep -Seconds 3
}
