{
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
    };
  };

  # Trusted server host keys. Add one with:
  #   ssh-keyscan -t ed25519 <host> >> ssh/known_hosts
  programs.ssh.knownHostsFiles = [ ../ssh/known_hosts ];
}
