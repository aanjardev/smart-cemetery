import 'dart:math' as math;

import 'package:flutter/services.dart';

import 'api.dart';

double haversine(double lat1, double lon1, double lat2, double lon2) {
  if (![lat1, lat2].every((v) => v.isFinite && v.abs() <= 90) ||
      ![lon1, lon2].every((v) => v.isFinite && v.abs() <= 180)) {
    throw const FormatException('Koordinat tidak valid.');
  }
  const radians = math.pi / 180;
  final a =
      math.pow(math.sin((lat2 - lat1) * radians / 2), 2) +
      math.cos(lat1 * radians) *
          math.cos(lat2 * radians) *
          math.pow(math.sin((lon2 - lon1) * radians / 2), 2);
  return 6371000 * 2 * math.asin(math.sqrt(a.clamp(0, 1)));
}

class NavigationNode {
  NavigationNode.fromJson(Json json)
    : id = json['id'] as String,
      label = json['label'] as String,
      kind = json['kind'] as String,
      latitude = (json['latitude'] as num).toDouble(),
      longitude = (json['longitude'] as num).toDouble() {
    if (id.isEmpty ||
        label.isEmpty ||
        !['ENTRANCE', 'INTERSECTION', 'BLOCK_ACCESS'].contains(kind)) {
      throw const FormatException('Node tidak valid.');
    }
    haversine(latitude, longitude, latitude, longitude);
  }
  final String id, label, kind;
  final double latitude, longitude;
}

class NavigationEdge {
  NavigationEdge.fromJson(Json json)
    : from = json['fromNodeId'] as String,
      to = json['toNodeId'] as String,
      meters = (json['distanceMeters'] as num).toDouble() {
    if (!meters.isFinite || meters <= 0 || from == to) {
      throw const FormatException('Jalur tidak valid.');
    }
  }
  final String from, to;
  final double meters;
}

class WalkingRoute {
  const WalkingRoute(this.nodes, this.meters);
  final List<NavigationNode> nodes;
  final double meters;
}

class NavigationGraph {
  NavigationGraph.fromJson(Json json)
    : cemeteryId = json['cemeteryId'] as String,
      nodes = (json['nodes'] as List)
          .map((n) => NavigationNode.fromJson(n as Json))
          .toList(),
      edges = (json['edges'] as List)
          .map((e) => NavigationEdge.fromJson(e as Json))
          .toList(),
      blockAccess = {} {
    final ids = nodes.map((n) => n.id).toSet();
    if (ids.length != nodes.length ||
        edges.any((e) => !ids.contains(e.from) || !ids.contains(e.to))) {
      throw const FormatException('Graph tidak konsisten.');
    }
    for (final access in json['blockAccess'] as List) {
      final blockId = access['blockId'] as String;
      final nodeId = access['nodeId'] as String;
      if (blockAccess.containsKey(blockId) || !ids.contains(nodeId)) {
        throw const FormatException('Akses blok tidak valid.');
      }
      blockAccess[blockId] = nodeId;
    }
  }
  final String cemeteryId;
  final List<NavigationNode> nodes;
  final List<NavigationEdge> edges;
  final Map<String, String> blockAccess;

  NavigationNode? nearest(double latitude, double longitude) {
    NavigationNode? best;
    var distance = double.infinity;
    for (final node in nodes) {
      final meters = haversine(
        latitude,
        longitude,
        node.latitude,
        node.longitude,
      );
      if (meters < distance) {
        best = node;
        distance = meters;
      }
    }
    return best;
  }

  WalkingRoute? shortestPath(String start, String target) {
    final byId = {for (final node in nodes) node.id: node};
    if (!byId.containsKey(start) || !byId.containsKey(target)) return null;
    final adjacency = <String, List<(String, double)>>{
      for (final id in byId.keys) id: [],
    };
    for (final edge in edges) {
      adjacency[edge.from]!.add((edge.to, edge.meters));
      adjacency[edge.to]!.add((edge.from, edge.meters));
    }
    final remaining = byId.keys.toSet();
    final distances = <String, double>{start: 0};
    final previous = <String, String>{};
    // ponytail: O(V²) for small manual campus graphs; use a heap for large graphs.
    while (remaining.isNotEmpty) {
      String? current;
      var distance = double.infinity;
      for (final id in remaining) {
        if ((distances[id] ?? double.infinity) < distance) {
          current = id;
          distance = distances[id]!;
        }
      }
      if (current == null) return null;
      if (current == target) {
        final path = <NavigationNode>[byId[current]!];
        while (previous.containsKey(current)) {
          current = previous[current]!;
          path.add(byId[current]!);
        }
        return WalkingRoute(path.reversed.toList(), distance);
      }
      remaining.remove(current);
      for (final (next, meters) in adjacency[current]!) {
        final candidate = distance + meters;
        if (remaining.contains(next) &&
            candidate < (distances[next] ?? double.infinity)) {
          distances[next] = candidate;
          previous[next] = current;
        }
      }
    }
    return null;
  }
}

Future<void> openCemeteryMaps(double latitude, double longitude) async {
  haversine(latitude, longitude, latitude, longitude);
  await const MethodChannel(
    'smart_cemetery/maps',
  ).invokeMethod<void>('open', {'latitude': latitude, 'longitude': longitude});
}
