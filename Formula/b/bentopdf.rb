class Bentopdf < Formula
  desc "Privacy-first PDF toolkit"
  homepage "https://bentopdf.com/"
  url "https://github.com/alam00000/bentopdf/archive/refs/tags/v2.8.12.tar.gz"
  sha256 "95b0bbbc798e550d6ad0aa59182a50c3e6ae64b79a360cf5a6a8888a06507525"
  license "AGPL-3.0-only"
  head "https://github.com/alam00000/bentopdf.git", branch: "main"

  depends_on "node"

  # Upstream's documented way to serve a static build with its `serve.json` headers
  resource "serve" do
    url "https://registry.npmjs.org/serve/-/serve-14.2.8.tgz"
    sha256 "0f2ae6020310e02a88a96d7a3593524c3cd36f90fbfa0887732a716041cc771d"
  end

  def install
    # Build the self-hosted variant without the bentopdf.com marketing pages
    ENV["SIMPLE_MODE"] = "true"
    system "npm", "install", *std_npm_args(prefix: false)
    system "npm", "run", "build"
    libexec.install "dist", "serve.json"

    resource("serve").stage do
      system "npm", "install", *std_npm_args
    end
    (bin/"bentopdf").write_env_script libexec/"bin/serve", "--config #{libexec}/serve.json #{libexec}/dist",
                                       NO_UPDATE_CHECK: "1"
  end

  service do
    run opt_bin/"bentopdf"
    keep_alive true
    log_path var/"log/bentopdf.log"
    error_log_path var/"log/bentopdf.log"
  end

  test do
    port = free_port
    pid = spawn bin/"bentopdf", "--no-clipboard", "--listen", port.to_s
    output = shell_output("curl --silent --include --retry 10 --retry-connrefused http://localhost:#{port}/merge-pdf")
    assert_match "Cross-Origin-Embedder-Policy: require-corp", output
    assert_match "Merge PDF", output
  ensure
    Process.kill("TERM", pid)
    Process.wait(pid)
  end
end
