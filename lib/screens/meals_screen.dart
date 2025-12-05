import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/meal_summary_model.dart';
import '../widgets/meal_card.dart';
import 'meal_detail_screen.dart';

class MealsScreen extends StatefulWidget {
  final String category;
  final List<MealSummary> favouriteMeals;
  final Function(MealSummary) onToggleFavourite;

  const MealsScreen({
    super.key,
    required this.category,
    required this.favouriteMeals,
    required this.onToggleFavourite,
  });

  @override
  State<MealsScreen> createState() => _MealsScreenState();
}

class _MealsScreenState extends State<MealsScreen> {
  final ApiService _api = ApiService();

  List<MealSummary> _meals = [];
  List<MealSummary> _filteredMeals = [];
  bool _loading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadMeals();
    _searchController.addListener(_onSearch);
  }

  void _onSearch() {
    final q = _searchController.text.toLowerCase();
    setState(() {
      if (q.isEmpty) {
        _filteredMeals = _meals;
      } else {
        _filteredMeals = _meals
            .where((m) => m.strMeal.toLowerCase().contains(q))
            .toList();
      }
    });
  }

  Future<void> _loadMeals() async {
    setState(() => _loading = true);
    try {
      final list = await _api.getMealsByCategory(widget.category);
      setState(() {
        _meals = list;
        _filteredMeals = list;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error loading meals: $e')));
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.category),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Search meals...',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadMeals,
              child: GridView.builder(
                padding: const EdgeInsets.all(10),
                gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.85,
                ),
                itemCount: _filteredMeals.length,
                itemBuilder: (context, index) {
                  final meal = _filteredMeals[index];
                  final isFav = widget.favouriteMeals
                      .any((m) => m.idMeal == meal.idMeal);
                  return MealCard(
                    meal: meal,
                    isFavourite: isFav,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MealDetailScreen(
                            mealId: meal.idMeal,
                            //mealName: meal.strMeal,
                          ),
                        ),
                      );
                    },
                    onFavouriteTap: () =>
                        widget.onToggleFavourite(meal),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
