import 'package:flutter/material.dart';

class PrescriptionDetailScreen extends StatelessWidget {
  final Map<String, dynamic> prescription;

  const PrescriptionDetailScreen({super.key, required this.prescription});

  @override
  Widget build(BuildContext context) {
    // Safely cast medicines list
    final medicines = (prescription['medicinesIssued'] as List<dynamic>?) ?? [];
    final images = (prescription['images'] as List<dynamic>?) ?? [];
    
    // Parse date
    String dateStr = "Unknown";
    if (prescription['dateOfIssue'] != null) {
      try {
        final date = DateTime.parse(prescription['dateOfIssue']);
        dateStr = "${date.day}/${date.month}/${date.year}";
      } catch (e) {
        dateStr = prescription['dateOfIssue'].toString().split('T')[0];
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Prescription Details", style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Card
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 4,
              shadowColor: Colors.blue.withOpacity(0.2),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.blue[50],
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.medical_services, color: Colors.blue),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                prescription['confirmedDisease'] ?? 
                                prescription['suspectedDisease'] ?? 
                                "General Consultation",
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Issued: $dateStr",
                                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (prescription['doctor']['name'] != null) ...[
                       const Padding(
                         padding: EdgeInsets.symmetric(vertical: 12),
                         child: Divider(),
                       ),
                       Row(
                         children: [
                           const Icon(Icons.person, size: 16, color: Colors.grey),
                           const SizedBox(width: 8),
                           Text("Dr. : ${prescription['doctor']['name']}", style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.w500)),
                         ],
                       )
                    ]
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Symptoms
            if (prescription['symptoms'] != null) ...[
              _buildSectionTitle("SYMPTOMS"),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange[100]!),
                ),
                child: Text(
                  prescription['symptoms'], 
                  style: TextStyle(fontSize: 16, color: Colors.orange[900], height: 1.4),
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Medicines Section (The Visual Update)
            _buildSectionTitle("MEDICINES"),
            if (medicines.isEmpty)
              const Text("No medicines listed.", style: TextStyle(color: Colors.grey))
            else
              ...medicines.map((med) => MedicineCard(medicine: med)),

            const SizedBox(height: 24),

            // Attached Files Section
            if (images.isNotEmpty) ...[
              _buildSectionTitle("ATTACHED FILES"),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.2,
                ),
                itemCount: images.length,
                itemBuilder: (context, index) {
                  final imageUrl = images[index];
                  return GestureDetector(
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (_) => Dialog(
                          insetPadding: EdgeInsets.zero,
                          backgroundColor: Colors.transparent,
                          child: Stack(
                            children: [
                              InteractiveViewer(child: Image.network(imageUrl)),
                              Positioned(
                                top: 20, right: 20,
                                child: IconButton(
                                  icon: const Icon(Icons.close, color: Colors.white, size: 30),
                                  onPressed: () => Navigator.pop(context),
                                ),
                              )
                            ],
                          ),
                        ),
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                        image: DecorationImage(
                          image: NetworkImage(imageUrl),
                          fit: BoxFit.cover,
                        ),
                        boxShadow: [
                          BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2))
                        ]
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                          child: Icon(Icons.visibility, color: Colors.white, size: 32),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(
        title, 
        style: const TextStyle(
          fontSize: 13, 
          fontWeight: FontWeight.bold, 
          color: Colors.grey, 
          letterSpacing: 1.2
        ),
      ),
    );
  }
}

// --- VISUAL MEDICINE CARD COMPONENT ---
class MedicineCard extends StatelessWidget {
  final dynamic medicine;

  const MedicineCard({super.key, required this.medicine});

  @override
  Widget build(BuildContext context) {
    // Parse fields safely
    final String name = medicine['name'] ?? 'Unknown Medicine';
    final String dosage = medicine['dosage']?.toString() ?? '1';
    final Map<String, dynamic> schedule = medicine['schedule'] ?? {};
    
    // Helper to get timing data safely
    Map<String, dynamic> getTiming(String key) {
      if (schedule[key] is Map<String, dynamic>) {
        return schedule[key];
      }
      return {'active': false};
    }

    final morning = getTiming('morning');
    final afternoon = getTiming('afternoon');
    final night = getTiming('night');

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Top Row: Name and Dosage Badge
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.green[50],
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.medication, color: Colors.green, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.blue.shade100),
                  ),
                  child: Text(
                    "Qty: $dosage",
                    style: TextStyle(color: Colors.blue[800], fontWeight: FontWeight.w600, fontSize: 12),
                  ),
                ),
              ],
            ),
            
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1),
            ),

            // Bottom Row: Visual Schedule
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildTimeSlot("Morning", Icons.wb_sunny_outlined, morning),
                _buildTimeSlot("Afternoon", Icons.wb_sunny, afternoon),
                _buildTimeSlot("Night", Icons.nights_stay_outlined, night),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeSlot(String label, IconData icon, Map<String, dynamic> data) {
    final bool isActive = data['active'] == true;
    final String mealTiming = data['mealTiming'] ?? ''; // 'before' or 'after'
    
    final color = isActive ? Colors.black87 : Colors.grey.shade300;
    final iconColor = isActive ? Colors.orange : Colors.grey.shade300;

    return Column(
      children: [
        // Time Label
        Text(
          label,
          style: TextStyle(fontSize: 11, color: isActive ? Colors.grey[700] : Colors.grey[300], fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 6),
        
        // Icon Circle
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isActive ? Colors.orange[50] : Colors.transparent,
            shape: BoxShape.circle,
            border: Border.all(color: isActive ? Colors.orange.shade100 : Colors.grey.shade200),
          ),
          child: Icon(icon, color: iconColor, size: 24),
        ),
        
        const SizedBox(height: 6),
        
        // Meal Pill
        if (isActive && mealTiming.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: mealTiming == 'after' ? Colors.green[50] : Colors.amber[50],
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: mealTiming == 'after' ? Colors.green[100]! : Colors.amber[100]!,
                width: 0.5
              )
            ),
            child: Text(
              mealTiming == 'after' ? "After Food" : "Before Food",
              style: TextStyle(
                fontSize: 10, 
                fontWeight: FontWeight.bold,
                color: mealTiming == 'after' ? Colors.green[800] : Colors.amber[800]
              ),
            ),
          )
        else
          // Placeholder to keep alignment consistent
          const SizedBox(height: 20, child: Center(child: Text("-", style: TextStyle(color: Colors.grey)))),
      ],
    );
  }
}
