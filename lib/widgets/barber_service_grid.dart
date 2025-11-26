import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme.dart';
import '../providers/barber_provider.dart';
import '../providers/cart_provider.dart';
import '../models/barber_service.dart';
import '../models/capster.dart';

class BarberServiceGrid extends StatefulWidget {
  const BarberServiceGrid({super.key});

  @override
  State<BarberServiceGrid> createState() => _BarberServiceGridState();
}

class _BarberServiceGridState extends State<BarberServiceGrid> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BarberProvider>().loadServices();
    });
  }

  void _showCapsterSelector(BuildContext context, BarberService service) {
    final barberProvider = context.read<BarberProvider>();

    if (barberProvider.capsters.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No capsters available'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Container(
          width: 500,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Pilih Capster',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                service.serviceName,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              ...barberProvider.capsters.map((capster) {
                return _buildCapsterTile(context, service, capster);
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCapsterTile(BuildContext context, BarberService service, Capster capster) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.grey.shade300),
        ),
        leading: CircleAvatar(
          radius: 30,
          backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
          backgroundImage: capster.photoUrl != null
              ? NetworkImage(capster.photoUrl!)
              : null,
          child: capster.photoUrl == null
              ? Text(
                  capster.avatarInitial,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
                )
              : null,
        ),
        title: Text(
          capster.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (capster.specialization != null)
              Text(capster.specialization!),
            Text(
              '${capster.experienceText} • ${capster.displayRating}',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
        onTap: () {
          context.read<CartProvider>().addBarberService(service, capster);
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${service.serviceName} with ${capster.name} added to cart'),
              duration: const Duration(seconds: 1),
              backgroundColor: AppTheme.successColor,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BarberProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (provider.services.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.content_cut,
                  size: 80,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  'No services available',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 0.75,
          ),
          itemCount: provider.services.length,
          itemBuilder: (context, index) {
            final service = provider.services[index];
            return BarberServiceCard(
              service: service,
              onTap: () => _showCapsterSelector(context, service),
            );
          },
        );
      },
    );
  }
}

class BarberServiceCard extends StatelessWidget {
  final BarberService service;
  final VoidCallback onTap;

  const BarberServiceCard({
    super.key,
    required this.service,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: AppTheme.cardDecoration,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Service Image
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.backgroundColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                  image: service.imageUrl != null
                      ? DecorationImage(
                          image: NetworkImage(service.imageUrl!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: service.imageUrl == null
                    ? Center(
                        child: Icon(
                          Icons.content_cut,
                          size: 60,
                          color: AppTheme.primaryColor.withOpacity(0.5),
                        ),
                      )
                    : null,
              ),
            ),

            // Service Info
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    service.serviceName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    service.formattedPrice,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.access_time,
                        size: 14,
                        color: AppTheme.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        service.durationText,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}