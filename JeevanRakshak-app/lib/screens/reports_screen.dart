import 'dart:io';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart'; // 1. Import this
import '../services/api_service.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  bool _isLoading = true;
  String? _error;
  List<dynamic> _reports = [];

  @override
  void initState() {
    super.initState();
    _fetchReports();
  }

  Future<void> _fetchReports() async {
    try {
      final data = await ApiService().getLabReports();
      if (mounted) {
        setState(() {
          _reports = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceAll("Exception:", "").trim();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text("Error: $_error", style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _error = null;
                });
                _fetchReports();
              },
              child: const Text("Retry"),
            ),
          ],
        ),
      );
    }

    if (_reports.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.folder_open, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              "No lab reports found",
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _reports.length,
      itemBuilder: (context, index) {
        final report = _reports[index];

        final name = report['documentName'] ?? "Unknown Document";
        final type = report['document_type'] ?? "Report";
        final fileUrl = report['file'];

        String dateStr = "";
        if (report['createdAt'] != null) {
          try {
            final date = DateTime.parse(report['createdAt']);
            dateStr = "${date.day}/${date.month}/${date.year}";
          } catch (e) {
            dateStr = report['createdAt'].toString().split('T')[0];
          }
        }

        return ReportTile(
          name: name,
          type: type,
          date: dateStr,
          fileUrl: fileUrl,
        );
      },
    );
  }
}

class ReportTile extends StatefulWidget {
  final String name;
  final String type;
  final String date;
  final String? fileUrl;

  const ReportTile({
    super.key,
    required this.name,
    required this.type,
    required this.date,
    required this.fileUrl,
  });

  @override
  State<ReportTile> createState() => _ReportTileState();
}

class _ReportTileState extends State<ReportTile> {
  bool _isDownloading = false;
  bool _isDownloaded = false;

  // Unified function for Download AND Open
  Future<void> _handleFile({bool openAfter = false}) async {
    if (widget.fileUrl == null) return;

    setState(() => _isDownloading = true);

    try {
      // 1. Determine Path
      Directory? dir;
      if (Platform.isAndroid) {
        dir = Directory('/storage/emulated/0/Download');
        if (!await dir.exists()) dir = await getExternalStorageDirectory();
      } else {
        dir = await getApplicationDocumentsDirectory();
      }

      if (dir == null) throw Exception("Storage path not found");

      // 2. Filename Logic
      final sanitizedName = widget.name
          .replaceAll(RegExp(r'[^\w\s]+'), '')
          .trim();
      String fileName = "${sanitizedName}_${widget.date.replaceAll('/', '-')}";
      if (!fileName.toLowerCase().endsWith('.pdf') &&
          !fileName.toLowerCase().endsWith('.jpg')) {
        fileName += ".pdf"; // Assume PDF if unknown
      }

      final savePath = "${dir.path}/$fileName";
      final file = File(savePath);

      // 3. Check if file already exists
      if (await file.exists()) {
        if (mounted) {
          setState(() {
            _isDownloaded = true;
            _isDownloading = false;
          });
          if (openAfter) {
            _openFile(savePath); // Open immediately if exists
          } else {
            _showSnack("File already exists in Downloads", Colors.blue);
          }
        }
        return; // Stop here
      }

      // 4. Download if not exists
      await Dio().download(widget.fileUrl!, savePath);

      if (mounted) {
        setState(() {
          _isDownloaded = true;
          _isDownloading = false;
        });

        if (openAfter) {
          _openFile(savePath);
        } else {
          _showSnack("Saved to Downloads: $fileName", Colors.green);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isDownloading = false);
        _showSnack("Action failed: $e", Colors.red);
      }
    }
  }

  Future<void> _openFile(String path) async {
    final result = await OpenFile.open(path);
    if (result.type != ResultType.done) {
      _showSnack("Could not open file: ${result.message}", Colors.orange);
    }
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      // Add InkWell for "Tap to Open" functionality
      child: InkWell(
        onTap: widget.fileUrl != null
            ? () => _handleFile(openAfter: true)
            : null,
        borderRadius: BorderRadius.circular(12),
        child: ListTile(
          leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
          title: Text(
            widget.name,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text("${widget.type} • ${widget.date}"),
          trailing: _buildTrailingButton(),
        ),
      ),
    );
  }

  Widget _buildTrailingButton() {
    if (_isDownloading) {
      return const SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(strokeWidth: 2.5),
      );
    }

    if (_isDownloaded) {
      // If downloaded, show a "Open" icon or Checkmark
      return IconButton(
        icon: const Icon(Icons.visibility, color: Colors.green),
        onPressed: () => _handleFile(openAfter: true),
      );
    }

    return IconButton(
      icon: const Icon(Icons.download_rounded),
      color: Colors.blue,
      onPressed: widget.fileUrl != null
          ? () => _handleFile(openAfter: false)
          : null,
    );
  }
}
