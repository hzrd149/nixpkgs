{
  lib,
  buildNpmPackage,
  fetchFromGitHub,
  nodejs,
}:

buildNpmPackage rec {
  pname = "cors-anywhere";
  version = "0.4.4";

  src = fetchFromGitHub {
    owner = "Rob--W";
    repo = "cors-anywhere";
    rev = version;
    hash = "sha256-ny9wJ6CAsa5nINoGWjVSlAJ/xMLG1BV3BoCwdenvY30=";
  };

  postPatch = ''
    cp ${./package-lock.json} package-lock.json
  '';

  npmDepsHash = "sha256-xFjm+jX/Mvmz/qr8hdaLwCUFsSV5ZNr5bSiAPs/XhPg=";

  dontNpmBuild = true;

  postInstall = ''
    mkdir -p $out/bin
    cat > $out/bin/cors-anywhere <<EOF
    #!/bin/sh
    exec ${nodejs}/bin/node $out/lib/node_modules/cors-anywhere/server.js "\$@"
    EOF
    chmod +x $out/bin/cors-anywhere
  '';

  meta = with lib; {
    description = "CORS Anywhere is a NodeJS reverse proxy which adds CORS headers to the proxied request";
    longDescription = ''
      CORS Anywhere helps to access data from other websites that are normally
      forbidden by the same-origin policy. It is a NodeJS reverse proxy which
      adds CORS headers to the proxied request.
    '';
    homepage = "https://github.com/Rob--W/cors-anywhere";
    license = licenses.mit;
    mainProgram = "cors-anywhere";
    platforms = platforms.all;
  };
}
