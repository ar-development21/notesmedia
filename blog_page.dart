import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_html/flutter_html.dart';
import 'package:intl/intl.dart'; // For formatting dates
import 'package:html/parser.dart'; // To parse HTML

class BlogPage extends StatefulWidget {
  const BlogPage({super.key});

  @override
  State<BlogPage> createState() => _BlogPageState();
}

class _BlogPageState extends State<BlogPage> {
  List blogs = [];
  bool isLoading = true;
  String error = "";

  @override
  void initState() {
    super.initState();
    fetchBlogs();
  }

  Future<void> fetchBlogs() async {
    try {
      final response = await http.get(Uri.parse("https://notesmedia.in/api/get_blogs"));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data["status"] == "success") {
          setState(() {
            blogs = data["data"];
            isLoading = false;
          });
        } else {
          setState(() {
            error = "No blogs found.";
            isLoading = false;
          });
        }
      } else {
        setState(() {
          error = "Failed to fetch blogs.";
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        error = "Error: $e";
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        color: Colors.grey[100],
        child: SafeArea(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Hero Banner
                Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.only(
                      bottomLeft: Radius.circular(24),
                      bottomRight: Radius.circular(24),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Blogs",
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Discover tips, strategies, and insights for your studies.",
                        style: GoogleFonts.poppins(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: TextField(
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: "Search blogs...",
                            hintStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            suffixIcon: const Icon(Icons.search, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Blog Posts
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Latest Posts",
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (isLoading)
                        const Center(child: CircularProgressIndicator())
                      else if (error.isNotEmpty)
                        Center(
                          child: Text(error,
                              style: GoogleFonts.poppins(color: Colors.red)),
                        )
                      else
                        Column(
                          children: blogs.map((blog) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => BlogDetailPage(blog: blog),
                                    ),
                                  );
                                },
                                child: _buildBlogCard(blog),
                              ),
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBlogCard(Map blog) {
    final String imageUrl = blog["thumbnail"] != null && blog["thumbnail"].toString().isNotEmpty
        ? "https://notesmedia.in/blog/${blog["thumbnail"]}"
        : "https://via.placeholder.com/300x150";
    final bool isTrending = (blog["views"] ?? 0) > 200;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.15),
            spreadRadius: 2,
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.network(
            imageUrl,
            height: 140,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              height: 140,
              color: Colors.grey[200],
              child: const Center(child: Icon(Icons.error, color: Colors.grey)),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  blog["blogTitle"] ?? "No Title",
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey[800],
                  ),
                ),
              ),
              if (isTrending)
                const Icon(Icons.local_fire_department, color: Colors.red, size: 20),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            blog["blogDescription"] ?? "",
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: Colors.grey[500],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.visibility, size: 16, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(
                    (blog["views"] ?? 0).toString(),
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.indigo[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  blog["categories"] ?? "General",
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: Colors.indigo[600],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class BlogDetailPage extends StatelessWidget {
  final Map blog;
  const BlogDetailPage({super.key, required this.blog});

  // Calculate reading time based on text length
  String calculateReadingTime(String htmlContent) {
    var document = parse(htmlContent);
    String text = document.body?.text ?? "";
    int words = text.split(RegExp(r'\s+')).length;
    int minutes = (words / 200).ceil(); // 200 words per minute
    return "$minutes min read";
  }

  @override
  Widget build(BuildContext context) {
    final String imageUrl = blog["thumbnail"] != null && blog["thumbnail"].toString().isNotEmpty
        ? "https://notesmedia.in/blog/${blog["thumbnail"]}"
        : "https://via.placeholder.com/300x150";

    final String htmlContent = blog["htmlContent"] ?? "<p>No content available</p>";
    final String readTime = calculateReadingTime(htmlContent);

    final DateFormat df = DateFormat('dd MMM yyyy');

    final String createdDate = blog["created_date"] != null
        ? df.format(DateTime.parse(blog["created_date"]))
        : "N/A";
    final String updatedDate = blog["updated_date"] != null
        ? df.format(DateTime.parse(blog["updated_date"]))
        : "N/A";

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF6366F1),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          blog["blogTitle"] ?? "Blog",
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                height: 200,
                color: Colors.grey[200],
                child: const Center(child: Icon(Icons.error, color: Colors.grey)),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              blog["blogTitle"] ?? "No Title",
              style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildBadge(Icons.calendar_today, "Posted: $createdDate", Colors.green),
                _buildBadge(Icons.update, "Updated: $updatedDate", Colors.orange),
                _buildBadge(Icons.visibility, "Views: ${blog["views"] ?? 0}", Colors.blue),
                _buildBadge(Icons.category, blog["categories"] ?? "General", Colors.purple),
                _buildBadge(Icons.access_time, readTime, Colors.redAccent),
              ],
            ),
            const SizedBox(height: 16),
            Html(
              data: htmlContent,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBadge(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
