{
  lib,
  buildGoModule,
  fetchFromGitHub,
}:

buildGoModule rec {
  pname = "imageproxy";
  version = "0.13.0";

  src = fetchFromGitHub {
    owner = "willnorris";
    repo = "imageproxy";
    rev = "v${version}";
    hash = "sha256-nB4Fip+eygIVkpCx4Cuewwn63tuL1SEFr164+VmmW1s=";
  };

  subPackages = [ "cmd/imageproxy" ];

  vendorHash = "sha256-/XIlWcrPqkRHiT9KsszZw7lsL1+kAaH1lopioNKu260=";

  ldflags = [
    "-s"
    "-w"
  ];

  meta = with lib; {
    description = "Caching, resizing image proxy written in Go";
    longDescription = ''
      imageproxy is a caching image proxy server written in Go. It supports
      basic image adjustments like resizing, cropping, and rotation; access
      control using allowed hosts list or request signing (HMAC-SHA256); and
      caching in-memory, on disk, or with Amazon S3, Google Cloud Storage,
      Azure Storage, or Redis.
    '';
    homepage = "https://github.com/willnorris/imageproxy";
    license = licenses.asl20;
    mainProgram = "imageproxy";
    platforms = platforms.unix;
  };
}
