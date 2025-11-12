import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/meal_detail_model.dart';
import 'package:url_launcher/url_launcher.dart';

class MealDetailScreen extends StatefulWidget {
  static const routeName = '/meal-detail';
  final String? mealId;
  const MealDetailScreen({this.mealId});

  @override
  _MealDetailScreenState createState() => _MealDetailScreenState();
}

class _MealDetailScreenState extends State<MealDetailScreen> {
  final ApiService api = ApiService();
  MealDetail? _meal;
  bool _loading = true;
  String? mealId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    mealId = widget.mealId ?? ModalRoute.of(context)!.settings.arguments as String?;
    _loadMeal();
  }

  Future<void> _loadMeal() async {
    if (mealId == null) return;
    setState(() => _loading = true);
    try {
      final detail = await api.getMealById(mealId!);
      setState(() => _meal = detail);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error loading meal')));
    } finally {
      setState(() => _loading = false);
    }
  }

  Widget _buildIngredients() {
    if (_meal == null) return SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: _meal!.ingredients.entries.map((e) {
        final ing = e.key;
        final measure = e.value;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2.0),
          child: Text('• $ing — ${measure.isEmpty ? '-' : measure}'),
        );
      }).toList(),
    );
  }

  void _openYoutube(String? url) async {
    if (url == null || url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No YouTube link available')),
      );
      return;
    }

    String link = url;
    if (!link.startsWith('http')) {
      link = 'https://$link';
    }

    final uri = Uri.parse(link);

    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open URL')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_meal?.strMeal ?? 'Recipe'),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator())
          : _meal == null
          ? Center(child: Text('No details'))
          : SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(_meal!.strMealThumb, fit: BoxFit.cover),
            ),
            SizedBox(height: 12),
            Text(_meal!.strMeal, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('Category: ${_meal!.strCategory} • Area: ${_meal!.strArea}'),
            SizedBox(height: 12),
            Text('Ingredients:', style: TextStyle(fontWeight: FontWeight.bold)),
            _buildIngredients(),
            SizedBox(height: 12),
            Text('Instructions:', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 6),
            Text(_meal!.strInstructions),
            SizedBox(height: 12),
            if (_meal?.strYoutube != null && _meal!.strYoutube!.isNotEmpty)
              ElevatedButton.icon(
                onPressed: () => _openYoutube(_meal!.strYoutube),
                icon: Icon(Icons.video_library),
                label: Text('Open YouTube'),
              ),
          ],
        ),
      ),
    );
  }
}
