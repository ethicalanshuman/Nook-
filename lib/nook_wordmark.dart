import 'package:flutter/material.dart';

const _nookOrange = Color(0xFFFF6B00);

class NookWordmarkPainter extends CustomPainter {
  const NookWordmarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Vector outline traced from the approved transparent NOOK wordmark.
    // Even-odd fill preserves the two inner counters of the connected O mark.
    final path = Path()..fillType = PathFillType.evenOdd;
    const contours = <List<Offset>>[
      [Offset(56.75,4.09),Offset(54.72,5.53),Offset(53.82,7.70),Offset(54.05,28.14),Offset(65.53,40.41),Offset(74.99,48.58),Offset(75.67,47.62),Offset(75.44,7.46),Offset(74.09,5.29),Offset(71.39,3.85)],
      [Offset(210.56,5.77),Offset(209.43,8.66),Offset(209.43,66.86),Offset(211.23,70.47),Offset(214.16,71.91),Offset(227.45,71.91),Offset(230.83,69.51),Offset(231.50,67.58),Offset(231.73,43.53),Offset(232.63,43.29),Offset(251.54,65.90),Offset(255.82,69.75),Offset(262.13,71.91),Offset(281.05,71.91),Offset(283.30,70.71),Offset(283.97,69.27),Offset(283.30,66.14),Offset(260.10,41.13),Offset(253.80,38.24),Offset(238.03,38.00),Offset(236.91,36.80),Offset(236.91,35.84),Offset(238.03,34.87),Offset(251.54,34.87),Offset(254.70,34.15),Offset(258.53,31.99),Offset(280.37,8.18),Offset(280.60,5.53),Offset(279.47,4.09),Offset(258.98,3.61),Offset(253.80,5.29),Offset(248.84,9.62),Offset(232.63,30.30),Offset(231.50,29.58),Offset(231.50,7.46),Offset(230.15,4.81),Offset(228.12,3.61),Offset(213.71,3.61)],
      [Offset(4.28,8.66),Offset(2.70,11.54),Offset(1.80,15.87),Offset(1.80,65.90),Offset(2.93,69.27),Offset(4.28,70.71),Offset(7.21,71.91),Offset(19.37,71.91),Offset(21.39,71.19),Offset(23.42,69.03),Offset(24.10,67.10),Offset(24.55,32.95),Offset(27.25,35.35),Offset(49.99,62.77),Offset(56.97,69.27),Offset(61.70,71.43),Offset(68.01,71.91),Offset(71.84,70.47),Offset(74.09,68.06),Offset(75.67,63.25),Offset(75.44,52.91),Offset(68.69,48.10),Offset(57.88,38.48),Offset(31.08,8.42),Offset(27.70,6.01),Offset(19.82,3.13),Offset(13.51,3.13),Offset(8.11,5.05)],
      [Offset(79.27,31.51),Offset(78.59,37.76),Offset(79.27,45.70),Offset(81.30,52.43),Offset(85.80,60.37),Offset(89.40,64.46),Offset(95.26,69.03),Offset(101.34,71.91),Offset(109.22,73.59),Offset(119.13,73.11),Offset(126.34,70.95),Offset(134.44,66.14),Offset(140.75,59.41),Offset(130.61,41.61),Offset(123.18,50.27),Offset(119.80,52.43),Offset(116.20,53.63),Offset(111.47,53.87),Offset(106.97,52.67),Offset(101.34,48.10),Offset(99.54,44.97),Offset(98.19,39.92),Offset(99.09,33.19),Offset(100.89,29.58),Offset(104.27,25.73),Offset(110.12,22.61),Offset(118.00,22.61),Offset(122.28,24.53),Offset(125.21,26.94),Offset(129.94,33.19),Offset(138.95,50.27),Offset(146.60,61.81),Offset(154.71,68.78),Offset(165.07,72.87),Offset(173.40,73.59),Offset(179.93,72.63),Offset(185.56,70.71),Offset(191.87,67.10),Offset(198.40,60.85),Offset(201.55,56.28),Offset(204.03,50.99),Offset(206.28,41.61),Offset(206.28,34.39),Offset(205.15,28.38),Offset(202.00,20.68),Offset(197.95,14.67),Offset(192.77,9.62),Offset(185.79,5.29),Offset(179.71,3.13),Offset(173.63,2.16),Offset(164.84,2.65),Offset(156.74,5.29),Offset(149.98,9.38),Offset(145.25,13.95),Offset(144.80,15.39),Offset(154.94,32.23),Offset(156.06,31.99),Offset(161.47,25.49),Offset(163.94,23.81),Offset(168.22,22.37),Offset(175.20,22.61),Offset(178.58,24.05),Offset(182.41,27.18),Offset(185.11,31.27),Offset(186.24,34.39),Offset(186.01,42.33),Offset(183.99,46.66),Offset(180.83,50.03),Offset(176.10,52.43),Offset(168.00,52.43),Offset(162.14,49.30),Offset(158.54,45.46),Offset(146.60,23.57),Offset(140.75,15.15),Offset(136.69,10.82),Offset(131.06,6.49),Offset(122.28,2.89),Offset(116.43,1.92),Offset(108.09,2.41),Offset(102.01,4.09),Offset(95.48,7.46),Offset(90.53,11.30),Offset(84.67,18.28),Offset(81.30,24.77)]
    ];
    for (final points in contours) {
      path.moveTo(points.first.dx, points.first.dy);
      for (final point in points.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      path.close();
    }
    canvas.save();
    canvas.scale(size.width / 286, size.height / 76);
    canvas.drawPath(path, Paint()..color = _nookOrange);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
