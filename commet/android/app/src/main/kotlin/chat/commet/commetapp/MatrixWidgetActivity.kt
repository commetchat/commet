package chat.commet.commetapp

import android.annotation.SuppressLint
import android.app.Activity
import android.content.res.AssetManager
import android.net.LocalSocket
import android.net.LocalSocketAddress
import android.os.Bundle
import android.util.DisplayMetrics
import android.util.Log
import android.view.View
import android.view.View.OVER_SCROLL_NEVER
import android.webkit.JavascriptInterface
import android.webkit.PermissionRequest
import android.webkit.WebChromeClient
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.activity.enableEdgeToEdge
import androidx.appcompat.app.AppCompatActivity
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.Dp
import androidx.core.graphics.Insets
import androidx.core.view.ViewCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.doOnAttach
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.InputStream
import java.util.zip.ZipEntry
import java.util.zip.ZipFile
import java.util.zip.ZipInputStream


private const val TAG = "WidgetActivity"


private fun Int.toDp(density: Density): Dp = with(density) { this@toDp.toDp() }


class ExtractedZip private constructor(
    private val files: Map<String, ByteArray>
) {
    fun getBytes(path: String): ByteArray? = files[path]

    companion object {

        fun read(
            input: InputStream,
        ): ExtractedZip {
            val files = linkedMapOf<String, ByteArray>()

            ZipInputStream(input).use { zip ->
                val buffer = ByteArray(8192)

                while (true) {
                    val entry: ZipEntry = zip.nextEntry ?: break

                    if (!entry.isDirectory) {
                        val output = ByteArrayOutputStream()

                        while (true) {
                            val count = zip.read(buffer)
                            if (count == -1) break

                            output.write(buffer, 0, count)
                        }

                        Log.i(TAG, "Read file from zip archive: " + entry.name)
                        files[entry.name] = output.toByteArray()
                    }

                    zip.closeEntry()
                }
            }

            return ExtractedZip(files.toMap())
        }
    }
}

class WidgetWebChromeClient : WebChromeClient {
    var privileged: Boolean = false;
    constructor(privileged: Boolean) {
        this.privileged = privileged;
    }

    override fun onPermissionRequest(request: PermissionRequest?) {
        Log.i(TAG, "WebChrome requesting permissions: " + request?.resources.toString())

        if(this.privileged) {
            request?.grant(request.resources);
        } else {
            request?.deny();
        }
    }
}
class WidgetWebViewClient : WebViewClient {

    var builtInZipAssets: ExtractedZip? = null

    constructor(view: android.view.View, webView: WebView, density: Density, builtInZip: ExtractedZip?) {
        this.builtInZipAssets = builtInZip

        ViewCompat.setOnApplyWindowInsetsListener(view) { v, insets ->
            val systemBars = insets.getInsets(WindowInsetsCompat.Type.systemBars())

            applySafeAreaInsetsToWebView(systemBars, webView, density)

            val edgeToEdge = true;
            if(edgeToEdge) {
               v.setPadding(0, 0, 0, 0);
            } else {
                v.setPadding(systemBars.left, systemBars.top, systemBars.right, systemBars.bottom);
            }
            insets
        }
    }

    private fun applySafeAreaInsetsToWebView(
        insets: Insets,
        webView: WebView?,
        density: Density){
        // Convert raw pixels to density independent pixels
        val top = insets.top.toDp(density);
        val right = insets.right.toDp(density);
        val bottom = insets.bottom.toDp(density);
        val left = insets.left.toDp(density);

        val safeAreaJs = """
            document.documentElement.style.setProperty('--safe-area-inset-top', '${top.value}px');
            document.documentElement.style.setProperty('--safe-area-inset-right', '${right.value}px');
            document.documentElement.style.setProperty('--safe-area-inset-bottom', '${bottom.value}px');
            document.documentElement.style.setProperty('--safe-area-inset-left', '${left.value}px');
            window.updateSafeAreas();
            """

        Log.d(TAG, "Injecting safe area variables!" + safeAreaJs)

        // Inject the density independent pixels into the CSS variables as CSS pixels
        webView?.evaluateJavascript(safeAreaJs, null)
    }

    override fun shouldInterceptRequest(
        view: WebView?,
        request: WebResourceRequest?
    ): WebResourceResponse? {
        Log.i(TAG, "Should intercept request? " + request?.url);
        if(builtInZipAssets == null) return super.shouldInterceptRequest(view, request);

        if(request?.url?.scheme == "http" && request?.url?.host == "localhost") {
            var path = request.url.path

            if(path != null) {

                var response = getFile(path);

                if(response == null) {
                    response = getFile("index.html")
                }

                if(response != null) {
                    return response
                }
            }
        }

        return super.shouldInterceptRequest(view, request)
    }

    fun getFile(path: String): WebResourceResponse? {
        var p = path
        Log.i(TAG, "Looking for path: " + path)

        if(p.startsWith("/")) {
            p = p.substring(1)
        }

        val file = this.builtInZipAssets?.getBytes(p) ?: return null;

        val extension = path.split(".").last();

        Log.i(TAG, "File extension: " + extension);

        var mime = mimeTypes.get(extension)

        Log.i(TAG, "Got mime type: " + mime);

        if(mime == null) {
            mime = "application/octet-stream";
        }

        return WebResourceResponse(mime, mime, ByteArrayInputStream(file));
    }
}

class MatrixWidgetActivity : AppCompatActivity() {
    private var socket: LocalSocket? = null;

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()

        val intent = getIntent()

        val socketPath = intent.getStringExtra("socket");
        var page = intent.getStringExtra("page");
        val builtInFile = intent.getStringExtra("builtInKey");

        Log.d(TAG, "Socket: $socket");

        setContentView(R.layout.activity_matrix_widget)


        val rootView = findViewById<View>(R.id.main);

        rootView.doOnAttach {
            val rootInsets = ViewCompat.getRootWindowInsets(rootView)

            val insets =
                rootInsets?.getInsets(WindowInsetsCompat.Type.systemBars())


            val density = Density(this)

            if(insets != null) {
                val top = insets.top.toDp(density);
                val right = insets.right.toDp(density);
                val bottom = insets.bottom.toDp(density);
                val left = insets.left.toDp(density);

                val safeAreaStr = "${left.value}px,${top.value}px,${right.value}px,${bottom.value}px";
                page = page!!.replace("%24chat.commet.safe_area", safeAreaStr);

                Log.i(TAG, "Added safe area to page");
            } else {
                Log.e(TAG, "Failed to get initial widget insets");
            }

            val webView: WebView = initWebView(page, builtInFile)

            val newSocket = LocalSocket();
            newSocket.connect(LocalSocketAddress(socketPath, LocalSocketAddress.Namespace.FILESYSTEM));

            socket = newSocket;
            readDataLoop(newSocket, webView, this);
        }
        WindowCompat.setDecorFitsSystemWindows(window, true)
    }

    @SuppressLint("SetJavaScriptEnabled")
    private fun initWebView(page: String?, builtInFileKey: String?): WebView {
        val webView: WebView = findViewById(R.id.webview);
        val view = findViewById<View>(R.id.main);
        val density = Density(this)

        var builtInZip: ExtractedZip? = null;

        if(builtInFileKey != null) {
            val asset = assets.open(builtInFileKey);
            Log.i(TAG, "got asset input stream: " + asset.toString())

            builtInZip = ExtractedZip.read(asset);

            webView.webChromeClient = WidgetWebChromeClient(true);
        }

        webView.webViewClient = WidgetWebViewClient(view, webView, density, builtInZip);

        webView.settings.javaScriptEnabled = true;

        if(builtInFileKey != null) {
            webView.settings.domStorageEnabled = false;
        } else {
            webView.settings.domStorageEnabled = true;
        }
        
        webView.setPadding(0, 0, 0, 0)
        webView.clipToPadding = false
        webView.loadDataWithBaseURL("http://localhost/commet_widget_runner", page!!, "text/html", "UTF-8", null);
        webView.addJavascriptInterface(this, "WidgetRunner");
        webView.overScrollMode = OVER_SCROLL_NEVER;
        return webView
    }

    fun readDataLoop(socket: LocalSocket, webView: WebView, activity: Activity) {
        CoroutineScope(Dispatchers.IO).launch {

            val lineBuffer = StringBuilder()
            val readBuffer = ByteArray(8096)

            while (socket.isConnected) {

                val read = socket.inputStream.read(readBuffer)
                if (read == -1) {
                    Log.d(TAG, "Socket Closed!!!");
                    withContext(Dispatchers.Main) {
                        activity.finishAndRemoveTask();
                    }
                    return@launch;
                }
                val dataStr = String(readBuffer, 0, read, Charsets.UTF_8)

                lineBuffer.append(dataStr)
                var idx = lineBuffer.indexOf("\n")

                while (idx >= 0) {

                    val line = lineBuffer.substring(0, idx)
                    lineBuffer.delete(0, idx + 1)
                    idx = lineBuffer.indexOf("\n")
                    val b64 = android.util.Base64.encodeToString(
                        line.toByteArray(),
                        android.util.Base64.NO_WRAP
                    )
                    withContext(Dispatchers.Main) {
                        webView.evaluateJavascript("window.onMessagePolyfill(\"$b64\")") {
                        }
                    }
                }
            }
        }
    }

    @JavascriptInterface
    fun send(data: String) {
        val writer = socket!!.outputStream.bufferedWriter();

        writer.write(data);
        writer.newLine();
        writer.flush();
    }
}


val mimeTypes = mapOf(
    "3g2" to "video/3gpp2",
"3gp" to "video/3gpp",
"3gpp" to "video/3gpp",
"3mf" to "model/3mf",
"aac" to "audio/aac",
"ac" to "application/pkix-attr-cert",
"adp" to "audio/adpcm",
"adts" to "audio/aac",
"ai" to "application/postscript",
"aml" to "application/automationml-aml+xml",
"amlx" to "application/automationml-amlx+zip",
"amr" to "audio/amr",
"apng" to "image/apng",
"appcache" to "text/cache-manifest",
"appinstaller" to "application/appinstaller",
"appx" to "application/appx",
"appxbundle" to "application/appxbundle",
"asc" to "application/pgp-keys",
"atom" to "application/atom+xml",
"atomcat" to "application/atomcat+xml",
"atomdeleted" to "application/atomdeleted+xml",
"atomsvc" to "application/atomsvc+xml",
"au" to "audio/basic",
"avci" to "image/avci",
"avcs" to "image/avcs",
"avif" to "image/avif",
"aw" to "application/applixware",
"bdoc" to "application/bdoc",
"bin" to "application/octet-stream",
"bmp" to "image/bmp",
"bpk" to "application/octet-stream",
"btf" to "image/prs.btif",
"btif" to "image/prs.btif",
"buffer" to "application/octet-stream",
"ccxml" to "application/ccxml+xml",
"cdfx" to "application/cdfx+xml",
"cdmia" to "application/cdmi-capability",
"cdmic" to "application/cdmi-container",
"cdmid" to "application/cdmi-domain",
"cdmio" to "application/cdmi-object",
"cdmiq" to "application/cdmi-queue",
"cer" to "application/pkix-cert",
"cgm" to "image/cgm",
"cjs" to "application/node",
"class" to "application/java-vm",
"coffee" to "text/coffeescript",
"conf" to "text/plain",
"cpl" to "application/cpl+xml",
"cpt" to "application/mac-compactpro",
"crl" to "application/pkix-crl",
"css" to "text/css",
"csv" to "text/csv",
"cu" to "application/cu-seeme",
"cwl" to "application/cwl",
"cww" to "application/prs.cww",
"davmount" to "application/davmount+xml",
"dbk" to "application/docbook+xml",
"deb" to "application/octet-stream",
"def" to "text/plain",
"deploy" to "application/octet-stream",
"dib" to "image/bmp",
"disposition-notification" to "message/disposition-notification",
"dist" to "application/octet-stream",
"distz" to "application/octet-stream",
"dll" to "application/octet-stream",
"dmg" to "application/octet-stream",
"dms" to "application/octet-stream",
"doc" to "application/msword",
"dot" to "application/msword",
"dpx" to "image/dpx",
"drle" to "image/dicom-rle",
"dsc" to "text/prs.lines.tag",
"dssc" to "application/dssc+der",
"dtd" to "application/xml-dtd",
"dump" to "application/octet-stream",
"dwd" to "application/atsc-dwd+xml",
"ear" to "application/java-archive",
"ecma" to "application/ecmascript",
"elc" to "application/octet-stream",
"emf" to "image/emf",
"eml" to "message/rfc822",
"emma" to "application/emma+xml",
"emotionml" to "application/emotionml+xml",
"eps" to "application/postscript",
"epub" to "application/epub+zip",
"exe" to "application/octet-stream",
"exi" to "application/exi",
"exp" to "application/express",
"exr" to "image/aces",
"ez" to "application/andrew-inset",
"fdf" to "application/fdf",
"fdt" to "application/fdt+xml",
"fits" to "image/fits",
"g3" to "image/g3fax",
"gbr" to "application/rpki-ghostbusters",
"geojson" to "application/geo+json",
"gif" to "image/gif",
"glb" to "model/gltf-binary",
"gltf" to "model/gltf+json",
"gml" to "application/gml+xml",
"gpx" to "application/gpx+xml",
"gram" to "application/srgs",
"grxml" to "application/srgs+xml",
"gxf" to "application/gxf",
"gz" to "application/gzip",
"h261" to "video/h261",
"h263" to "video/h263",
"h264" to "video/h264",
"heic" to "image/heic",
"heics" to "image/heic-sequence",
"heif" to "image/heif",
"heifs" to "image/heif-sequence",
"hej2" to "image/hej2k",
"held" to "application/atsc-held+xml",
"hjson" to "application/hjson",
"hlp" to "application/winhlp",
"hqx" to "application/mac-binhex40",
"hsj2" to "image/hsj2",
"htm" to "text/html",
"html" to "text/html",
"ics" to "text/calendar",
"ief" to "image/ief",
"ifb" to "text/calendar",
"iges" to "model/iges",
"igs" to "model/iges",
"img" to "application/octet-stream",
"in" to "text/plain",
"ini" to "text/plain",
"ink" to "application/inkml+xml",
"inkml" to "application/inkml+xml",
"ipfix" to "application/ipfix",
"iso" to "application/octet-stream",
"its" to "application/its+xml",
"jade" to "text/jade",
"jar" to "application/java-archive",
"jhc" to "image/jphc",
"jls" to "image/jls",
"jp2" to "image/jp2",
"jpe" to "image/jpeg",
"jpeg" to "image/jpeg",
"jpf" to "image/jpx",
"jpg" to "image/jpeg",
"jpg2" to "image/jp2",
"jpgm" to "image/jpm",
"jpgv" to "video/jpeg",
"jph" to "image/jph",
"jpm" to "image/jpm",
"jpx" to "image/jpx",
"js" to "text/javascript",
"json" to "application/json",
"json5" to "application/json5",
"jsonld" to "application/ld+json",
"jsonml" to "application/jsonml+json",
"jsx" to "text/jsx",
"jt" to "model/jt",
"jxl" to "image/jxl",
"jxr" to "image/jxr",
"jxra" to "image/jxra",
"jxrs" to "image/jxrs",
"jxs" to "image/jxs",
"jxsc" to "image/jxsc",
"jxsi" to "image/jxsi",
"jxss" to "image/jxss",
"kar" to "audio/midi",
"ktx" to "image/ktx",
"ktx2" to "image/ktx2",
"less" to "text/less",
"lgr" to "application/lgr+xml",
"list" to "text/plain",
"litcoffee" to "text/coffeescript",
"log" to "text/plain",
"lostxml" to "application/lost+xml",
"lrf" to "application/octet-stream",
"m1v" to "video/mpeg",
"m21" to "application/mp21",
"m2a" to "audio/mpeg",
"m2t" to "video/mp2t",
"m2ts" to "video/mp2t",
"m2v" to "video/mpeg",
"m3a" to "audio/mpeg",
"m4a" to "audio/mp4",
"m4p" to "application/mp4",
"m4s" to "video/iso.segment",
"ma" to "application/mathematica",
"mads" to "application/mads+xml",
"maei" to "application/mmt-aei+xml",
"man" to "text/troff",
"manifest" to "text/cache-manifest",
"map" to "application/json",
"mar" to "application/octet-stream",
"markdown" to "text/markdown",
"mathml" to "application/mathml+xml",
"mb" to "application/mathematica",
"mbox" to "application/mbox",
"md" to "text/markdown",
"mdx" to "text/mdx",
"me" to "text/troff",
"mesh" to "model/mesh",
"meta4" to "application/metalink4+xml",
"metalink" to "application/metalink+xml",
"mets" to "application/mets+xml",
"mft" to "application/rpki-manifest",
"mid" to "audio/midi",
"midi" to "audio/midi",
"mime" to "message/rfc822",
"mj2" to "video/mj2",
"mjp2" to "video/mj2",
"mjs" to "text/javascript",
"mml" to "text/mathml",
"mods" to "application/mods+xml",
"mov" to "video/quicktime",
"mp2" to "audio/mpeg",
"mp21" to "application/mp21",
"mp2a" to "audio/mpeg",
"mp3" to "audio/mpeg",
"mp4" to "video/mp4",
"mp4a" to "audio/mp4",
"mp4s" to "application/mp4",
"mp4v" to "video/mp4",
"mpd" to "application/dash+xml",
"mpe" to "video/mpeg",
"mpeg" to "video/mpeg",
"mpf" to "application/media-policy-dataset+xml",
"mpg" to "video/mpeg",
"mpg4" to "video/mp4",
"mpga" to "audio/mpeg",
"mpp" to "application/dash-patch+xml",
"mrc" to "application/marc",
"mrcx" to "application/marcxml+xml",
"ms" to "text/troff",
"mscml" to "application/mediaservercontrol+xml",
"msh" to "model/mesh",
"msi" to "application/octet-stream",
"msix" to "application/msix",
"msixbundle" to "application/msixbundle",
"msm" to "application/octet-stream",
"msp" to "application/octet-stream",
"mtl" to "model/mtl",
"mts" to "video/mp2t",
"musd" to "application/mmt-usd+xml",
"mxf" to "application/mxf",
"mxmf" to "audio/mobile-xmf",
"mxml" to "application/xv+xml",
"n3" to "text/n3",
"nb" to "application/mathematica",
"nq" to "application/n-quads",
"nt" to "application/n-triples",
"obj" to "model/obj",
"oda" to "application/oda",
"oga" to "audio/ogg",
"ogg" to "audio/ogg",
"ogv" to "video/ogg",
"ogx" to "application/ogg",
"omdoc" to "application/omdoc+xml",
"onepkg" to "application/onenote",
"onetmp" to "application/onenote",
"onetoc" to "application/onenote",
"onetoc2" to "application/onenote",
"opf" to "application/oebps-package+xml",
"opus" to "audio/ogg",
"otf" to "font/otf",
"owl" to "application/rdf+xml",
"oxps" to "application/oxps",
"p10" to "application/pkcs10",
"p7c" to "application/pkcs7-mime",
"p7m" to "application/pkcs7-mime",
"p7s" to "application/pkcs7-signature",
"p8" to "application/pkcs8",
"pdf" to "application/pdf",
"pfr" to "application/font-tdpfr",
"pgp" to "application/pgp-encrypted",
"pkg" to "application/octet-stream",
"pki" to "application/pkixcmp",
"pkipath" to "application/pkix-pkipath",
"pls" to "application/pls+xml",
"png" to "image/png",
"prc" to "model/prc",
"prf" to "application/pics-rules",
"provx" to "application/provenance+xml",
"ps" to "application/postscript",
"pskcxml" to "application/pskc+xml",
"pti" to "image/prs.pti",
"qt" to "video/quicktime",
"raml" to "application/raml+yaml",
"rapd" to "application/route-apd+xml",
"rdf" to "application/rdf+xml",
"relo" to "application/p2p-overlay+xml",
"rif" to "application/reginfo+xml",
"rl" to "application/resource-lists+xml",
"rld" to "application/resource-lists-diff+xml",
"rmi" to "audio/midi",
"rnc" to "application/relax-ng-compact-syntax",
"rng" to "application/xml",
"roa" to "application/rpki-roa",
"roff" to "text/troff",
"rq" to "application/sparql-query",
"rs" to "application/rls-services+xml",
"rsat" to "application/atsc-rsat+xml",
"rsd" to "application/rsd+xml",
"rsheet" to "application/urc-ressheet+xml",
"rss" to "application/rss+xml",
"rtf" to "text/rtf",
"rtx" to "text/richtext",
"rusd" to "application/route-usd+xml",
"s3m" to "audio/s3m",
"sbml" to "application/sbml+xml",
"scq" to "application/scvp-cv-request",
"scs" to "application/scvp-cv-response",
"sdp" to "application/sdp",
"senmlx" to "application/senml+xml",
"sensmlx" to "application/sensml+xml",
"ser" to "application/java-serialized-object",
"setpay" to "application/set-payment-initiation",
"setreg" to "application/set-registration-initiation",
"sgi" to "image/sgi",
"sgm" to "text/sgml",
"sgml" to "text/sgml",
"shex" to "text/shex",
"shf" to "application/shf+xml",
"shtml" to "text/html",
"sieve" to "application/sieve",
"sig" to "application/pgp-signature",
"sil" to "audio/silk",
"silo" to "model/mesh",
"siv" to "application/sieve",
"slim" to "text/slim",
"slm" to "text/slim",
"sls" to "application/route-s-tsid+xml",
"smi" to "application/smil+xml",
"smil" to "application/smil+xml",
"snd" to "audio/basic",
"so" to "application/octet-stream",
"spdx" to "text/spdx",
"spp" to "application/scvp-vp-response",
"spq" to "application/scvp-vp-request",
"spx" to "audio/ogg",
"sql" to "application/sql",
"sru" to "application/sru+xml",
"srx" to "application/sparql-results+xml",
"ssdl" to "application/ssdl+xml",
"ssml" to "application/ssml+xml",
"stk" to "application/hyperstudio",
"stl" to "model/stl",
"stpx" to "model/step+xml",
"stpxz" to "model/step-xml+zip",
"stpz" to "model/step+zip",
"styl" to "text/stylus",
"stylus" to "text/stylus",
"svg" to "image/svg+xml",
"svgz" to "image/svg+xml",
"swidtag" to "application/swid+xml",
"t" to "text/troff",
"t38" to "image/t38",
"td" to "application/urc-targetdesc+xml",
"tei" to "application/tei+xml",
"teicorpus" to "application/tei+xml",
"text" to "text/plain",
"tfi" to "application/thraud+xml",
"tfx" to "image/tiff-fx",
"tif" to "image/tiff",
"tiff" to "image/tiff",
"toml" to "application/toml",
"tr" to "text/troff",
"trig" to "application/trig",
"ts" to "video/mp2t",
"tsd" to "application/timestamped-data",
"tsv" to "text/tab-separated-values",
"ttc" to "font/collection",
"ttf" to "font/ttf",
"ttl" to "text/turtle",
"ttml" to "application/ttml+xml",
"txt" to "text/plain",
"u3d" to "model/u3d",
"u8dsn" to "message/global-delivery-status",
"u8hdr" to "message/global-headers",
"u8mdn" to "message/global-disposition-notification",
"u8msg" to "message/global",
"ubj" to "application/ubjson",
"uri" to "text/uri-list",
"uris" to "text/uri-list",
"urls" to "text/uri-list",
"vcard" to "text/vcard",
"vrml" to "model/vrml",
"vtt" to "text/vtt",
"vxml" to "application/voicexml+xml",
"war" to "application/java-archive",
"wasm" to "application/wasm",
"wav" to "audio/wav",
"weba" to "audio/webm",
"webm" to "video/webm",
"webmanifest" to "application/manifest+json",
"webp" to "image/webp",
"wgsl" to "text/wgsl",
"wgt" to "application/widget",
"wif" to "application/watcherinfo+xml",
"wmf" to "image/wmf",
"woff" to "font/woff",
"woff2" to "font/woff2",
"wrl" to "model/vrml",
"wsdl" to "application/wsdl+xml",
"wspolicy" to "application/wspolicy+xml",
"x3d" to "model/x3d+xml",
"x3db" to "model/x3d+fastinfoset",
"x3dbz" to "model/x3d+binary",
"x3dv" to "model/x3d-vrml",
"x3dvz" to "model/x3d+vrml",
"x3dz" to "model/x3d+xml",
"xaml" to "application/xaml+xml",
"xav" to "application/xcap-att+xml",
"xca" to "application/xcap-caps+xml",
"xcs" to "application/calendar+xml",
"xdf" to "application/xcap-diff+xml",
"xdssc" to "application/dssc+xml",
"xel" to "application/xcap-el+xml",
"xenc" to "application/xenc+xml",
"xer" to "application/patch-ops-error+xml",
"xfdf" to "application/xfdf",
"xht" to "application/xhtml+xml",
"xhtml" to "application/xhtml+xml",
"xhvml" to "application/xv+xml",
"xlf" to "application/xliff+xml",
"xm" to "audio/xm",
"xml" to "text/xml",
"xns" to "application/xcap-ns+xml",
"xop" to "application/xop+xml",
"xpl" to "application/xproc+xml",
"xsd" to "application/xml",
"xsf" to "application/prs.xsf+xml",
"xsl" to "application/xml",
"xslt" to "application/xml",
"xspf" to "application/xspf+xml",
"xvm" to "application/xv+xml",
"xvml" to "application/xv+xml",
"yaml" to "text/yaml",
"yang" to "application/yang",
"yin" to "application/yin+xml",
"yml" to "text/yaml",
"zip" to "application/zip"
)