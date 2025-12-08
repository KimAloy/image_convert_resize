import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/selected_image_model.dart';
import '../services/get_output_folder.dart';
import '../services/range_input_formatter.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'package:flutter_image_compress/flutter_image_compress.dart';

class ConverterHome extends StatefulWidget {
  const ConverterHome({super.key});

  @override
  State<ConverterHome> createState() => _ConverterHomeState();
}

class _ConverterHomeState extends State<ConverterHome> {
  final TextEditingController _qualityController = TextEditingController();
  final TextEditingController _resizeController = TextEditingController();
  final int minValue = 1;
  final int qualityMaxValue = 100;
  final int resizeMaxValue = 9999;

  final ImagePicker _picker = ImagePicker();
  final List<String> formats = ['jpg', 'jpeg', 'png', 'webp'];
  List<SelectedImage> selectedImages = [];
  String selectedFormat = 'jpg';

  bool _isConverting = false;
  double _progress = 0.0;
  bool _convertSuccessful = false;
  bool _isSelectingImages = false;

  Future<void> pickImages() async {
    setState(() => _convertSuccessful = false);
    final List<XFile> images = await _picker.pickMultiImage();
    if (images.isNotEmpty) {
      setState(() => _isSelectingImages = true);
      selectedImages.clear();
      for (final img in images) {
        final bytes = await File(img.path).readAsBytes();
        final decoded = await decodeImageFromList(bytes);
        selectedImages.add(
          SelectedImage(
            image: img,
            width: decoded.width,
            height: decoded.height,
          ),
        );
      }
      setState(() => _isSelectingImages = false);
    }
  }

  Future<void> _convertImages() async {
    double resize = _resizeController.text.trim().isNotEmpty
        ? double.parse(_resizeController.text.trim())
        : 100;
    double quality = _qualityController.text.trim().isNotEmpty
        ? double.parse(_qualityController.text.trim())
        : 100;

    setState(() {
      _isConverting = true;
      _progress = 0.0;
    });

    final outputFolder = await getOutputFolder();
    final total = selectedImages.length;

    for (int i = 0; i < total; i++) {
      final img = selectedImages[i];

      final inputPath = img.image.path;
      final fileName = inputPath.split('/').last.split('.').first;
      final outputPath =
          "$outputFolder/$fileName${DateTime.now().millisecond}"
          "${DateTime.now().microsecond}.$selectedFormat";

      final resized = img.resizeByPercent(resize);
      final rawBytes = await File(inputPath).readAsBytes();

      final result = await FlutterImageCompress.compressWithList(
        rawBytes,
        quality: quality.toInt(),
        format: _getFormat(selectedFormat),
        minWidth: resized.width,
        minHeight: resized.height,
      );

      File(outputPath).writeAsBytesSync(result);

      // UPDATE PROGRESS HERE
      setState(() {
        _progress = (i + 1) / total; // 0.1 → 1.0
      });
    }

    setState(() {
      _isConverting = false;
      _convertSuccessful = true;
    });

    // Increment counter and maybe request review
    _incrementSubmitCount();
  }

  CompressFormat _getFormat(String f) {
    switch (f) {
      case 'png':
        return CompressFormat.png;
      case 'jpeg':
      case 'jpg':
        return CompressFormat.jpeg;
      case 'webp':
        return CompressFormat.webp;
      default:
        return CompressFormat.jpeg;
    }
  }

  bool _isAdLoaded = false;
  BannerAd? _bannerAd;

  _loadBannerAd() {
    _bannerAd = BannerAd(
      // adUnitId: 'ca-app-pub-5626733991488257/8268590026',
      adUnitId: 'ca-app-pub-5626733991488257/7514212878',
      size: AdSize.banner,
      request: AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          setState(() {
            _isAdLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          debugPrint('** Ad failed to load: $error **');
        },
      ),
    );

    _bannerAd!.load();
  }

  final InAppReview _inAppReview = InAppReview.instance;
  int _submitCount = 0;

  @override
  void initState() {
    super.initState();
    _loadBannerAd();
    _loadSubmitCount();
  }

  Future<void> _loadSubmitCount() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      _submitCount = prefs.getInt('submitCount') ?? 0;
    });
  }

  Future<void> _incrementSubmitCount() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    _submitCount++;
    await prefs.setInt('submitCount', _submitCount);
    debugPrint('** submitCount = ${prefs.getInt('submitCount')} **');

    if (_submitCount >= 3) {
      _requestReview();
      // Optionally reset counter if you want to ask again in future
      await prefs.setInt('submitCount', 0);
    }
  }

  Future<void> _requestReview() async {
    if (await _inAppReview.isAvailable()) {
      _inAppReview.requestReview();
    } else {
      // Optional: redirect to store listing if review dialog not available
      _inAppReview.openStoreListing(
        appStoreId: 'ca-app-pub-5626733991488257~5460687187',
      );
    }
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    _qualityController.dispose();
    _resizeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      //  Set the behavior to ensure it catches taps in empty space
      behavior: HitTestBehavior.opaque,
      onTap: () {
        FocusScope.of(context).unfocus();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Image Convert + Resize'),
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        ),
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _isSelectingImages
                        ? Row(
                            children: [
                              SizedBox(
                                width: 30,
                                height: 30,
                                child: CircularProgressIndicator(
                                  color: Colors.green,
                                ),
                              ),
                              SizedBox(width: 10),
                              Text(
                                'Loading Photos... ',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              Text(
                                'Photos Selected: ',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Text('${selectedImages.length} '),
                            ],
                          ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(
                          context,
                        ).colorScheme.inversePrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(0),
                        ),
                      ),
                      onPressed: pickImages,
                      child: const Text('SELECT PHOTOS'),
                    ),
                  ],
                ),

                const SizedBox(height: 20),
                const Text(
                  "Output Format",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),

                _selectFormat(),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Image Quality: ',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        _qualityTextField(),
                        Text('%'),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Resize: ',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        _resizeTextField(),
                        Text('%'),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 15),
                _convertSuccessful
                    ? _successWidget()
                    : Center(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.inversePrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(0),
                            ),
                          ),
                          onPressed:
                              _isSelectingImages ||
                                  _isConverting ||
                                  selectedImages.isEmpty
                              ? null
                              : () {
                                  // hide keyboard
                                  HitTestBehavior.opaque;
                                  FocusScope.of(context).unfocus();
                                  //convert images
                                  _convertImages();
                                },
                          child: _isConverting
                              ? _isConvertingWidget()
                              : Text('CONVERT PHOTOS'),
                        ),
                      ),
                SizedBox(height: 150),
              ],
            ),
          ),
        ),
        // 🎯 Put the BannerAd in bottomNavigationBar
        bottomNavigationBar: _isAdLoaded
            ? SizedBox(
                height: _bannerAd!.size.height.toDouble(),
                child: AdWidget(ad: _bannerAd!),
              )
            : SizedBox.shrink(),
      ),
    );
  }

  Widget _isConvertingWidget() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            value: _progress, // 0.0 → 1.0
            backgroundColor: Colors.white, // faint full circle
            valueColor: AlwaysStoppedAnimation<Color>(
              Colors.green, // progress color
            ),
          ),
        ),
        SizedBox(width: 8),
        Text(
          "${(_progress * 100).toStringAsFixed(0)}% Converting. ",
          style: TextStyle(color: Colors.green.shade600),
        ),
        Text("Please wait...", style: TextStyle(color: Colors.blue)),
      ],
    );
  }

  Widget _successWidget() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle, color: Colors.green),
            SizedBox(width: 8),
            Text(
              'Success',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ],
        ),
        SizedBox(height: 2),
        Text(
          '${selectedImages.length > 1 ? 'Photos' : 'Photo'}'
          ' successfully saved in: ',
          style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold),
        ),
        SelectableText(
          'Download/Image Convert + Resize',
          style: TextStyle(
            color: Colors.green,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _selectFormat() {
    return RadioGroup<String>(
      groupValue: selectedFormat,
      onChanged: (String? value) {
        setState(() {
          selectedFormat = value!;
          _convertSuccessful = false;
        });
      },
      child: Wrap(
        spacing: 8,
        children: formats.map((format) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Radio<String>(
                value: format,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              GestureDetector(
                onTap: () => setState(() {
                  selectedFormat = format;
                  _convertSuccessful = false;
                }),
                child: Text(format.toUpperCase()),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _qualityTextField() {
    return SizedBox(
      width: 35,
      child: TextField(
        onChanged: (_) => setState(() => _convertSuccessful = false),
        controller: _qualityController,
        keyboardType: TextInputType.number,
        // Shows number keyboard
        decoration: InputDecoration(hintText: '100', border: InputBorder.none),
        inputFormatters: [
          // Allows only digits (0-9)
          FilteringTextInputFormatter.digitsOnly,
          // Allows only a maximum value of 100
          RangeInputFormatter(min: minValue, max: qualityMaxValue),
          // Custom formatter
        ],
      ),
    );
  }

  Widget _resizeTextField() {
    return SizedBox(
      width: 40,
      child: TextField(
        onChanged: (_) => setState(() => _convertSuccessful = false),
        controller: _resizeController,
        keyboardType: TextInputType.number,
        // Shows number keyboard
        decoration: InputDecoration(hintText: '100', border: InputBorder.none),
        inputFormatters: [
          // Allows only digits (0-9)
          FilteringTextInputFormatter.digitsOnly,
          // Allows only a maximum value of 100
          RangeInputFormatter(min: minValue, max: resizeMaxValue),
          // Custom formatter
        ],
      ),
    );
  }
}
