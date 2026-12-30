import 'package:flutter/cupertino.dart';

class TabProvider extends ChangeNotifier {
  int _selectedIndex = 0;
  int get selectedIndex => _selectedIndex;

  void setSelectedIndex(int index, {bool force = false}) {
    if (force || _selectedIndex != index) {
      _selectedIndex = index;
      notifyListeners();
    }
  }
}
