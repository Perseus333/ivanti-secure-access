final: _prev: {
  ivanti-cef = final.callPackage ./ivanti-cef.nix { };
  ivanti-secure-access = final.callPackage ./ivanti-secure-access.nix {
  	  cef = final.ivanti-cef; 
  };
}
