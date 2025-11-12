import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/meal_summary_model.dart';
import '../widgets/meal_card.dart';
import 'meal_detail_screen.dart';

class MealsScreen extends StatefulWidget {
  static const routeName = '/meals';
  @override
  _MealsScreenState createState() => _MealsScreenState();
}

class _MealsScreenState extends State<MealsScreen> {
  final ApiService api = ApiService();
  List<MealSummary> _meals = [];
  List<MealSummary> _filtered = [];
  bool _loading = true;
  final TextEditingController _searchController = TextEditingController();
  late String category;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)!.settings.arguments;
    category = args is String ? args : '';
    _loadMeals();
    _searchController.addListener(_onSearch);
  }

  void _onSearch() {
    final q = _searchController.text.toLowerCase();
    setState(() {
      if (q.isEmpty) _filtered = _meals;
      else _filtered = _meals.where((m) => m.strMeal.toLowerCase().contains(q)).toList();
    });
  }

  Future<void> _loadMeals() async {
    setState(() => _loading = true);
    try {
      final list = await api.getMealsByCategory(category);
      setState(() {
        _meals = list;
        _filtered = list;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error loading meals')));
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Meals: $category'),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator())
          : Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search meals in this category...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadMeals,
              child: GridView.builder(
                padding: const EdgeInsets.all(8),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.9,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: _filtered.length,
                itemBuilder: (ctx, i) {
                  final meal = _filtered[i];
                  return GestureDetector(
                    onTap: () {
                      Navigator.of(context).pushNamed(
                        MealDetailScreen.routeName,
                        arguments: meal.idMeal,
                      );
                    },
                    child: MealCard(meal: meal),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
