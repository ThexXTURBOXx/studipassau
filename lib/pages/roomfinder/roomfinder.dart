import 'package:easy_search_bar_2/easy_search_bar_2.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart';
import 'package:http/retry.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sprintf/sprintf.dart';
import 'package:studipassau/constants.dart';
import 'package:studipassau/drawer/drawer.dart';
import 'package:studipassau/pages/roomfinder/widgets/buildings.dart';
import 'package:studipassau/util/geo.dart';
import 'package:studipassau/util/navigation.dart';

const routeRoomFinder = '/roomfinder';

final _osmHttpClient = RetryClient(Client());

class RoomFinderPage extends StatefulWidget {
  const RoomFinderPage({super.key});

  @override
  State<StatefulWidget> createState() => _RoomFinderPagePageState();
}

class _RoomFinderPagePageState extends State<RoomFinderPage>
    with TickerProviderStateMixin {
  MapController controller = MapController();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      DiagnosticsProperty<MapController>('controller', controller),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: EasySearchBar2<Building>(
      title: Text(context.i18n.roomFinderTitle),
      onSearch: (value) {},
      searchHintText: context.i18n.searchBuildings,
      asyncSuggestions: (searchValue) async => searchBuildings(searchValue),
      suggestionToString: (value) => '${value.name} (${value.abbrev})',
      onSuggestionTap: (value) =>
          controller.move(value.polygon.boundingBox.center, 18),
    ),
    drawer: const StudiPassauDrawer(DrawerItem.roomFinder),
    body: FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: const LatLng(48.567369, 13.451903),
        minZoom: 10,
        initialZoom: 15.5,
        maxZoom: 18,
        onTap: (pos, point) async {
          for (final building in buildings) {
            if (isPointInPolygon(point, building.polygon)) {
              await showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text('${building.name} (${building.abbrev})'),
                  content: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(formatEntry(context.i18n.address, building.address)),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.map),
                        label: Text(context.i18n.openInMaps),
                        style: ButtonStyle(
                          minimumSize: WidgetStateProperty.all(
                            const Size.fromHeight(35),
                          ),
                        ),
                        onPressed: () async => launchUriForce(
                          Uri(
                            scheme: 'geo',
                            host: 'ul',
                            queryParameters: {'q': building.address},
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
              break;
            }
          }
        },
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: packageInfo.packageName,
          tileProvider: NetworkTileProvider(httpClient: _osmHttpClient),
        ),
        MarkerLayer(markers: markers),
        PolygonLayer(polygons: polygons),
        SafeArea(
          child: ExpandableAttributionLayer(
            initialExpansionDuration: const Duration(seconds: 5),
            expandedBuilder: (context) => Text.rich(
              maxLines: 1,
              softWrap: false,
              TextSpan(
                children: [
                  const TextSpan(text: '© '),
                  TextSpan(
                    text: 'OpenStreetMap',
                    style: TextStyle(
                      decoration: TextDecoration.underline,
                      decorationColor: DefaultTextStyle.of(context).style.color,
                    ),
                    recognizer: TapGestureRecognizer()
                      ..onTap = () async => launchUri(
                        Uri.https('openstreetmap.org', '/copyright'),
                      ),
                  ),
                  const TextSpan(text: ' contributors'),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );

  String formatEntry(String category, String? detail) =>
      detail != null ? '${sprintf(category, [detail])}\n' : '';
}
