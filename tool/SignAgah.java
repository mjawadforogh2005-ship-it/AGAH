import java.io.*;
import java.nio.file.*;
import java.security.MessageDigest;
import java.util.*;
import java.util.stream.Stream;
import java.util.zip.ZipEntry;
import java.util.zip.ZipFile;
import java.util.zip.ZipOutputStream;
import java.nio.charset.StandardCharsets;

/**
 * Run locally with the JDK from Android Studio. No program arguments include
 * a password. The Android and JDK command-line tools prompt directly.
 */
class SignAgah {
  static final boolean WINDOWS=System.getProperty("os.name").startsWith("Windows");
  static final Path HOME=Path.of(System.getProperty("user.home"));
  static final Path BIN=Path.of(System.getProperty("java.home"),"bin");
  static final String EXT=WINDOWS?".exe":"";
  static final Path STORE=HOME.resolve("Agah-Private");
  static final Path KEY=STORE.resolve("agah-owner.p12");
  // Public SHA-256 digest of the certificate used by the 1.2.0 release.
  static final String EXPECTED_CERT="99efc0e0478ed0f4b1ee4214b7550bc907eb7aae8854015539ea3380d5ec80ab";
  static final String EXPECTED_INPUT="84e025a4fc687fe11c0ccea7e1b046c32d183f8ad97829b74a78e506fa08d3de";
  static final String ALIAS="agah";
  static String fingerprint(Path path)throws Exception {
    var md=MessageDigest.getInstance("SHA-256");
    try(var in=Files.newInputStream(path)){var buf=new byte[65536];int l;while((l=in.read(buf))!=-1)md.update(buf,0,l);}
    return HexFormat.of().formatHex(md.digest());
  }
  static void run(String... command)throws Exception {
    if(new ProcessBuilder(command).inheritIO().start().waitFor()!=0)
      throw new IOException("Command failed. Check the message above. Do not create a replacement key.");
  }
  static Path findSigner()throws IOException {
    var roots=new ArrayList<Path>();
    for(var v:List.of("ANDROID_HOME","ANDROID_SDK_ROOT")){
      if(System.getenv(v)!=null)roots.add(Path.of(System.getenv(v)));
    }
    if(System.getenv("LOCALAPPDATA")!=null)roots.add(Path.of(System.getenv("LOCALAPPDATA"),"Android","Sdk"));
    roots.add(HOME.resolve("Android/Sdk"));
    for(var sdk:roots){
      var folder=sdk.resolve("build-tools");
      if(!Files.isDirectory(folder))continue;
      try(Stream<Path> dirs=Files.list(folder)){
        for(var dir:dirs.sorted(Comparator.reverseOrder()).toList()){
          var jar=dir.resolve("lib/apksigner.jar");
          if(Files.isRegularFile(jar))return jar;
        }
      }
    }
    throw new IOException("Install Android SDK Build-Tools in Android Studio's SDK Manager, or set ANDROID_HOME to your SDK.");
  }
  public static void main(String[] args){
    try{sign(args);}catch(Exception error){System.err.println("STOP: "+error.getMessage());System.exit(1);}
  }

  static void verify(String java, String signer, Path signed) throws Exception {
    var task = new ProcessBuilder(java, "-Duser.language=en", "-jar", signer, "verify",
        "--verbose", "--print-certs", signed.toString())
        .redirectError(ProcessBuilder.Redirect.INHERIT).start();
    String report;
    try (var out = task.getInputStream()) {
      report = new String(out.readAllBytes(), StandardCharsets.UTF_8);
    }
    if (task.waitFor() != 0) throw new IOException("Android rejected the APK signature.");
    String expected = "Signer #1 certificate SHA-256 digest: " + EXPECTED_CERT;
    boolean rightCertificate = report.lines().map(String::trim).anyMatch(expected::equalsIgnoreCase);
    if (!rightCertificate || !report.lines().map(String::trim).anyMatch("Number of signers: 1"::equals)) {
      throw new IOException("Different signing certificate. Restore the original Agah key. No update was exported.");
    }
    System.out.println("Android signature verified. Certificate matches the 1.2.0 release.");
  }

  static void zipForSharing(Path apk, Path archive) throws Exception {
    try (var out = new ZipOutputStream(new BufferedOutputStream(Files.newOutputStream(
        archive, StandardOpenOption.CREATE_NEW)))) {
      out.setLevel(5);
      out.putNextEntry(new ZipEntry("Agah.apk"));
      Files.copy(apk, out);
      out.closeEntry();
    }
    try (var zip = new ZipFile(archive.toFile())) {
      var item = zip.getEntry("Agah.apk");
      if (zip.size() != 1 || item == null || item.getSize() != Files.size(apk)) {
        throw new IOException("The installation archive is incomplete.");
      }
      var hash = MessageDigest.getInstance("SHA-256");
      try (var in = zip.getInputStream(item)) {
        byte[] block = new byte[65536];
        int count;
        while ((count = in.read(block)) != -1) hash.update(block, 0, count);
      }
      if (!HexFormat.of().formatHex(hash.digest()).equals(fingerprint(apk))) {
        throw new IOException("The archived file does not match the APK.");
      }
    }
  }

  static void sign(String[] args) throws Exception {
    if (System.console() == null)
      throw new IOException("Open Sign-Agah.cmd directly, without redirecting input.");
    if (args.length > 1) throw new IOException("Expected at most one local APK path.");
    Path input = (args.length == 0 ? Path.of("Agah-unsigned.apk") : Path.of(args[0]))
        .toAbsolutePath().normalize();
    if (!Files.isRegularFile(input)) throw new IOException("Extract the whole folder before starting.");
    if (args.length == 0 && !EXPECTED_INPUT.equals(fingerprint(input)))
      throw new IOException("Unexpected release input. Extract a fresh copy of the update package.");
    if (!Files.isRegularFile(KEY))
      throw new IOException("Original key missing. Restore from a private backup at " + KEY);
    Path folder = Path.of("").toAbsolutePath();
    Path output = folder.resolve("Agah.apk");
    Path archive = folder.resolve(args.length == 0 ? "Agah-1.3.0-Share.zip" : "Agah-Share.zip");
    if (Files.exists(output) || Files.exists(archive))
      throw new IOException("Previous output found. Archive both outputs separately, or use a fresh folder.");
    String signer = findSigner().toString();
    String java = BIN.resolve("java" + EXT).toString();
    System.out.println("Using your existing local key. Enter the original keystore password.");
    System.out.println("Characters stay hidden. The app PIN is a separate code.");
    Path tmp = Files.createTempDirectory(folder, "agah-sign-");
    Path signed = tmp.resolve("signed.apk");
    Path zipped = tmp.resolve("share.zip");
    try {
      run(java, "-jar", signer, "sign", "--ks", KEY.toString(), "--ks-key-alias", ALIAS,
          "--v4-signing-enabled", "false", "--out", signed.toString(), input.toString());
      verify(java, signer, signed);
      System.out.println("Preparing the share ZIP. Please wait...");
      zipForSharing(signed, zipped);
      String digest = fingerprint(signed);
      Files.move(signed, output);
      Files.move(zipped, archive);
      System.out.println("Verified. Ready to share.");
      System.out.println("Install: " + output);
      System.out.println("Share:   " + archive);
      System.out.println("APK SHA-256: " + digest);
    } finally {
      Files.deleteIfExists(signed);
      Files.deleteIfExists(zipped);
      Files.deleteIfExists(tmp.resolve("signed.apk.idsig"));
      Files.deleteIfExists(tmp);
    }
  }
}
