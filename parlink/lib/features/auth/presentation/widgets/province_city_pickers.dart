import 'package:flutter/material.dart';
import 'package:parlink/features/auth/data/auth_repository.dart';
import 'package:parlink/features/auth/domain/models/auth_models.dart';

/// Cascading province → city pickers backed by `/api/provinces` and `/api/cities`.
class ProvinceCityPickers extends StatefulWidget {
  const ProvinceCityPickers({
    required this.onCityChanged,
    this.initialProvinceId,
    this.initialCityId,
    this.enabled = true,
    super.key,
  });

  final ValueChanged<CityOption?> onCityChanged;
  final int? initialProvinceId;
  final int? initialCityId;
  final bool enabled;

  @override
  State<ProvinceCityPickers> createState() => _ProvinceCityPickersState();
}

class _ProvinceCityPickersState extends State<ProvinceCityPickers> {
  final _auth = AuthRepository();

  List<ProvinceOption> _provinces = [];
  List<CityOption> _cities = [];
  ProvinceOption? _selectedProvince;
  CityOption? _selectedCity;

  bool _loadingProvinces = true;
  bool _loadingCities = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProvinces();
  }

  Future<void> _loadProvinces() async {
    setState(() {
      _loadingProvinces = true;
      _error = null;
    });
    try {
      final provinces = await _auth.fetchProvinces();
      if (!mounted) return;

      ProvinceOption? selected;
      if (widget.initialProvinceId != null) {
        for (final province in provinces) {
          if (province.id == widget.initialProvinceId) {
            selected = province;
            break;
          }
        }
      }

      setState(() {
        _provinces = provinces;
        _selectedProvince = selected;
        _loadingProvinces = false;
      });

      if (selected != null) {
        await _loadCities(selected.id, preferCityId: widget.initialCityId);
      }
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingProvinces = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _loadCities(int provinceId, {int? preferCityId}) async {
    setState(() {
      _loadingCities = true;
      _cities = [];
      _selectedCity = null;
      _error = null;
    });
    widget.onCityChanged(null);

    try {
      final cities = await _auth.fetchCities(provinceId: provinceId);
      if (!mounted) return;

      CityOption? selected;
      if (preferCityId != null) {
        for (final city in cities) {
          if (city.id == preferCityId) {
            selected = city;
            break;
          }
        }
      }

      setState(() {
        _cities = cities;
        _selectedCity = selected;
        _loadingCities = false;
      });
      widget.onCityChanged(selected);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingCities = false;
        _error = error.toString();
      });
    }
  }

  void _onProvinceSelected(ProvinceOption? province) {
    setState(() {
      _selectedProvince = province;
      _selectedCity = null;
      _cities = [];
    });
    widget.onCityChanged(null);
    if (province != null) {
      _loadCities(province.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingProvinces) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownMenu<ProvinceOption>(
          width: double.infinity,
          enableFilter: true,
          requestFocusOnTap: true,
          label: const Text('استان'),
          initialSelection: _selectedProvince,
          enabled: widget.enabled,
          onSelected: _onProvinceSelected,
          dropdownMenuEntries: _provinces
              .map(
                (province) => DropdownMenuEntry(
                  value: province,
                  label: province.name,
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 14),
        if (_loadingCities)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(child: CircularProgressIndicator()),
          )
        else
          DropdownMenu<CityOption>(
            key: ValueKey(_selectedProvince?.id ?? 0),
            width: double.infinity,
            enableFilter: true,
            requestFocusOnTap: true,
            label: const Text('شهر'),
            initialSelection: _selectedCity,
            enabled: widget.enabled && _selectedProvince != null,
            onSelected: (city) {
              setState(() => _selectedCity = city);
              widget.onCityChanged(city);
            },
            dropdownMenuEntries: _cities
                .map(
                  (city) => DropdownMenuEntry(
                    value: city,
                    label: city.label,
                  ),
                )
                .toList(),
          ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(
            _error!,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: const Color(0xFFE53935),
                ),
          ),
        ],
      ],
    );
  }
}

