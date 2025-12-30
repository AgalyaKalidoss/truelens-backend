import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  runApp(TrueLensApp());
}

final String backend = "http://10.0.2.2:5000"; // Change if using real device

class TrueLensApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TrueLens',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        primaryColor: Colors.teal,
        textTheme: GoogleFonts.poppinsTextTheme(
          ThemeData.dark().textTheme,
        ),
      ),
      home: SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 2), () {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => LoginPage()));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset('assets/logo.png', height: 120),
            const SizedBox(height: 20),
            Text("TrueLens",
                style: TextStyle(fontSize: 32, color: Colors.tealAccent)),
          ],
        ),
      ),
    );
  }
}

class LoginPage extends StatefulWidget {
  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController emailCtrl = TextEditingController();
  final TextEditingController passCtrl = TextEditingController();
  bool isLogin = true;

  Future<void> handleAuth() async {
    String endpoint = isLogin ? "/login" : "/signup";
    final response = await http.post(Uri.parse("$backend$endpoint"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "email": emailCtrl.text,
          "password": passCtrl.text,
        }));

    final data = jsonDecode(response.body);
    if (data["ok"] == true) {
      if (data.containsKey("access_token")) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString("token", data["access_token"]);
      }
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => HomePage()));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data["error"] ?? "Login Failed")));
    }
  }

  void guestMode() {
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => HomePage()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              children: [
                Image.asset('assets/logo.png', height: 100),
                const SizedBox(height: 10),
                Text("TrueLens", style: TextStyle(fontSize: 28)),
                const SizedBox(height: 30),
                TextField(
                  controller: emailCtrl,
                  decoration: InputDecoration(labelText: "Email"),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: InputDecoration(labelText: "Password"),
                ),
                const SizedBox(height: 30),
                ElevatedButton(
                    onPressed: handleAuth,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.teal, minimumSize: Size(120, 40)),
                    child: Text(isLogin ? "Login" : "Sign Up")),
                TextButton(
                  onPressed: () => setState(() => isLogin = !isLogin),
                  child: Text(isLogin
                      ? "Create a new account"
                      : "Already have an account? Login"),
                ),
                const SizedBox(height: 20),
                TextButton(
                  onPressed: guestMode,
                  child: Text("Continue as Guest",
                      style: TextStyle(color: Colors.grey)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: Text("TrueLens")),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset('assets/logo.png', height: 100),
              const SizedBox(height: 20),
              Text("Choose an option",
                  style: TextStyle(fontSize: 20, color: Colors.white70)),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => NewsCheckerPage()));
                },
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal, minimumSize: Size(200, 45)),
                child: Text("News Checker"),
              ),
              const SizedBox(height: 15),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => BreakingNewsPage()));
                },
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal, minimumSize: Size(200, 45)),
                child: Text("Breaking News"),
              ),
              const SizedBox(height: 15),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => SearchNewsPage()));
                },
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal, minimumSize: Size(200, 45)),
                child: Text("Search News"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class NewsCheckerPage extends StatefulWidget {
  @override
  _NewsCheckerPageState createState() => _NewsCheckerPageState();
}

class _NewsCheckerPageState extends State<NewsCheckerPage> {
  final TextEditingController newsCtrl = TextEditingController();
  String? result;
  double? confidence;
  List? keywords;

  Future<void> checkNews() async {
    final res = await http.post(Uri.parse("$backend/check"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"text": newsCtrl.text}));
    final data = jsonDecode(res.body);
    setState(() {
      result = data["verdict"];
      confidence = data["confidence"];
      keywords = data["keywords"];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("News Checker")),
      backgroundColor: Colors.black,
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: newsCtrl,
              maxLines: 5,
              decoration: InputDecoration(
                  hintText: "Paste or type your news text here"),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: checkNews,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
              child: Text("Check"),
            ),
            const SizedBox(height: 20),
            if (result != null)
              Card(
                color: result == "FAKE" ? Colors.redAccent : Colors.green,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Text("Verdict: $result",
                          style: TextStyle(fontSize: 18, color: Colors.white)),
                      if (confidence != null)
                        Text("Confidence: ${(confidence! * 100).toStringAsFixed(2)}%",
                            style: TextStyle(color: Colors.white70)),
                      if (keywords != null)
                        Text("Keywords: ${keywords!.join(', ')}",
                            style: TextStyle(color: Colors.white70)),
                    ],
                  ),
                ),
              )
          ],
        ),
      ),
    );
  }
}

class BreakingNewsPage extends StatefulWidget {
  @override
  _BreakingNewsPageState createState() => _BreakingNewsPageState();
}

class _BreakingNewsPageState extends State<BreakingNewsPage> {
  List newsList = [];

  Future<void> fetchBreakingNews() async {
    final res = await http.get(Uri.parse("$backend/breaking"));
    final data = jsonDecode(res.body);
    setState(() {
      newsList = data["articles"] ?? [];
    });
  }

  @override
  void initState() {
    super.initState();
    fetchBreakingNews();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Breaking News")),
      backgroundColor: Colors.black,
      body: newsList.isEmpty
          ? Center(child: CircularProgressIndicator(color: Colors.teal))
          : ListView.builder(
              itemCount: newsList.length,
              itemBuilder: (context, index) {
                final news = newsList[index];
                return ListTile(
                  title: Text(news["title"] ?? "",
                      style: TextStyle(color: Colors.white)),
                  subtitle: Text(news["source"] ?? "",
                      style: TextStyle(color: Colors.white70)),
                  onTap: () async {
                    final url = Uri.parse(news["url"]);
                    if (await canLaunchUrl(url)) {
                      await launchUrl(url);
                    }
                  },
                );
              }),
    );
  }
}

class SearchNewsPage extends StatefulWidget {
  @override
  _SearchNewsPageState createState() => _SearchNewsPageState();
}

class _SearchNewsPageState extends State<SearchNewsPage> {
  final TextEditingController searchCtrl = TextEditingController();
  List results = [];

  Future<void> searchNews() async {
    final res = await http.get(
        Uri.parse("$backend/search?q=${Uri.encodeComponent(searchCtrl.text)}"));
    final data = jsonDecode(res.body);
    setState(() {
      results = data["articles"] ?? [];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Search News")),
      backgroundColor: Colors.black,
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: searchCtrl,
              decoration: InputDecoration(hintText: "Enter topic to search"),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
                onPressed: searchNews,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
                child: Text("Search")),
            const SizedBox(height: 20),
            Expanded(
              child: results.isEmpty
                  ? Center(child: Text("No results", style: TextStyle(color: Colors.white70)))
                  : ListView.builder(
                      itemCount: results.length,
                      itemBuilder: (context, index) {
                        final item = results[index];
                        return ListTile(
                          title: Text(item["title"] ?? "",
                              style: TextStyle(color: Colors.white)),
                          subtitle: Text(item["source"] ?? "",
                              style: TextStyle(color: Colors.white70)),
                          onTap: () async {
                            final url = Uri.parse(item["url"]);
                            if (await canLaunchUrl(url)) {
                              await launchUrl(url);
                            }
                          },
                        );
                      },
                    ),
            )
          ],
        ),
      ),
    );
  }
}
