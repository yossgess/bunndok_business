import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/document_model.dart';

/// Widget to display parsed document data
class ParsedDataCard extends StatelessWidget {
  final ParsedDocumentData parsedData;

  const ParsedDataCard({
    required this.parsedData,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  Icons.receipt_long,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Extracted Data',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const Divider(height: 24),
            _buildDataSection(context),
            if (parsedData.items.isNotEmpty) ...<Widget>[
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 16),
              _buildLineItemsSection(context),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDataSection(BuildContext context) {
    return Column(
      children: <Widget>[
        if (parsedData.merchantName != null)
          _buildDataRow(
            context,
            'Merchant',
            parsedData.merchantName!,
            Icons.store,
          ),
        if (parsedData.transactionDate != null)
          _buildDataRow(
            context,
            'Date',
            DateFormat('MMM d, yyyy').format(parsedData.transactionDate!),
            Icons.calendar_today,
          ),
        if (parsedData.totalAmount != null)
          _buildDataRow(
            context,
            'Total',
            '${parsedData.currency ?? ''} ${parsedData.totalAmount!.toStringAsFixed(2)}',
            Icons.attach_money,
            isHighlighted: true,
          ),
        if (parsedData.subtotal != null)
          _buildDataRow(
            context,
            'Subtotal',
            '${parsedData.currency ?? ''} ${parsedData.subtotal!.toStringAsFixed(2)}',
            Icons.shopping_cart,
          ),
        if (parsedData.taxAmount != null)
          _buildDataRow(
            context,
            'Tax',
            '${parsedData.currency ?? ''} ${parsedData.taxAmount!.toStringAsFixed(2)}',
            Icons.receipt,
          ),
        if (parsedData.receiptNumber != null)
          _buildDataRow(
            context,
            'Receipt #',
            parsedData.receiptNumber!,
            Icons.confirmation_number,
          ),
        if (parsedData.paymentMethod != null)
          _buildDataRow(
            context,
            'Payment',
            parsedData.paymentMethod!,
            Icons.payment,
          ),
        if (_isAllFieldsNull())
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: Column(
                children: <Widget>[
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 48,
                    color: Colors.orange[300],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No data could be extracted',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Try scanning again with better lighting',
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDataRow(
    BuildContext context,
    String label,
    String value,
    IconData icon, {
    bool isHighlighted = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isHighlighted
                  ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.1)
                  : Colors.grey[200],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 20,
              color: isHighlighted
                  ? Theme.of(context).colorScheme.primary
                  : Colors.grey[600],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: isHighlighted ? FontWeight.bold : FontWeight.w600,
                    color: isHighlighted
                        ? Theme.of(context).colorScheme.primary
                        : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLineItemsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(
              Icons.list,
              size: 20,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 8),
            Text(
              'Line Items',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...parsedData.items.map((LineItem item) => _buildLineItem(context, item)),
      ],
    );
  }

  Widget _buildLineItem(BuildContext context, LineItem item) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(Icons.circle, size: 6, color: Colors.grey),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  item.description,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (item.quantity != null || item.unitPrice != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      <String>[
                        if (item.quantity != null) 'Qty: ${item.quantity}',
                        if (item.unitPrice != null)
                          'Price: ${item.unitPrice!.toStringAsFixed(2)}',
                      ].join(' • '),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ),
          if (item.totalPrice != null)
            Text(
              item.totalPrice!.toStringAsFixed(2),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }

  bool _isAllFieldsNull() {
    return parsedData.merchantName == null &&
        parsedData.transactionDate == null &&
        parsedData.totalAmount == null &&
        parsedData.taxAmount == null &&
        parsedData.subtotal == null &&
        parsedData.receiptNumber == null &&
        parsedData.paymentMethod == null &&
        parsedData.items.isEmpty;
  }
}
