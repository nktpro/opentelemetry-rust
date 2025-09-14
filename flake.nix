{
  description = "OpenTelemetry Rust - Observability framework for cloud-native software";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/25.05";
    flake-utils.url = "github:numtide/flake-utils";
    rust-overlay.url = "github:oxalica/rust-overlay";
  };

  outputs = { self, nixpkgs, flake-utils, rust-overlay }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        overlays = [ (import rust-overlay) ];
        pkgs = import nixpkgs {
          inherit system overlays;
        };
        
        # Use Rust 1.82+ to meet ICU dependency requirements (icu_* packages require 1.82+)
        # while still being compatible with project MSRV requirements
        rust = pkgs.rust-bin.stable."1.82.0".default.override {
          extensions = [ "rust-src" "rust-analyzer" ];
        };
        
        # Build dependencies
        buildDeps = with pkgs; [
          # Rust toolchain
          rust
          
          # Protobuf compiler for gRPC code generation
          protobuf
          
          # Git for semantic conventions generation
          git
          
          # Standard build tools
          pkg-config
          openssl
          
          # Additional tools that might be needed
          curl
          wget
          
          # For running tests and examples
          cargo-nextest
          
          # For formatting and linting
          rustfmt
          clippy
          
          # For semantic conventions generation (optional)
          docker
          
          # For running scripts
          bash
          coreutils
          findutils
          gnumake
        ];
      in
      {
        devShells.default = pkgs.mkShell {
          buildInputs = buildDeps;
          
          # Set environment variables
          shellHook = ''
            echo "OpenTelemetry Rust Development Environment"
            echo "=========================================="
            echo "Rust version: $(rustc --version)"
            echo "Cargo version: $(cargo --version)"
            echo "Protobuf version: $(protoc --version)"
            echo ""
            echo "Available commands:"
            echo "  cargo build          - Build the workspace"
            echo "  cargo test           - Run tests"
            echo "  cargo check          - Check code without building"
            echo "  cargo clippy          - Run clippy lints"
            echo "  cargo fmt            - Format code"
            echo "  cargo nextest run    - Run tests with nextest"
            echo ""
            echo "Examples:"
            echo "  cargo run --example grpc-server -p tracing-grpc"
            echo "  cargo run --example grpc-client -p tracing-grpc"
            echo ""
            
            # Set RUST_BACKTRACE for better error messages
            export RUST_BACKTRACE=1
            
            # Ensure protoc is available in PATH
            export PATH="${pkgs.protobuf}/bin:$PATH"
          '';
          
          # Ensure all necessary environment variables are set
          PROTOC = "${pkgs.protobuf}/bin/protoc";
          PROTOC_INCLUDE = "${pkgs.protobuf}/include";
        };
        
        # Provide packages for building
        packages.default = pkgs.stdenv.mkDerivation {
          name = "opentelemetry-rust";
          src = ./.;
          
          nativeBuildInputs = buildDeps;
          
          buildPhase = ''
            cargo build --release --workspace
          '';
          
          installPhase = ''
            mkdir -p $out/bin
            find target/release -maxdepth 1 -type f -executable -exec cp {} $out/bin/ \;
          '';
        };
        
        # Development shell with additional tools
        devShells.full = pkgs.mkShell {
          buildInputs = buildDeps ++ (with pkgs; [
            # Additional development tools
            cargo-edit
            cargo-audit
            cargo-deny
            cargo-outdated
            cargo-tree
            cargo-expand
            cargo-machete
            
            # Documentation tools
            mdbook
            
            # Performance analysis
            perf-tools
            
            # Network tools for testing
            netcat
            socat
          ]);
          
          shellHook = ''
            echo "OpenTelemetry Rust Full Development Environment"
            echo "==============================================="
            echo "Additional tools available:"
            echo "  cargo audit           - Security audit"
            echo "  cargo deny            - License and security checks"
            echo "  cargo outdated        - Check for outdated dependencies"
            echo "  cargo tree            - Show dependency tree"
            echo "  cargo expand          - Show macro expansion"
            echo "  cargo machete         - Remove unused dependencies"
            echo "  mdbook serve          - Serve documentation"
            echo ""
          '';
        };
      });
}
