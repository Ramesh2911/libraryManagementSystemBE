import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/admin_route_names.dart';
import '../../../app/theme/admin_colors.dart';
import '../../../app/theme/admin_text_styles.dart';
import '../../../core/layout/admin_scaffold.dart';
import '../../../core/services/demo_notification_service.dart';
import '../../../core/utils/currency_formatters.dart';
import '../../../core/utils/date_formatters.dart';
import '../../../core/widgets/admin_breadcrumbs.dart';
import '../../../core/widgets/admin_page_header.dart';
import '../providers/invoices_provider.dart';

class InvoicePreviewScreen extends StatelessWidget {
  const InvoicePreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final invProvider = Provider.of<InvoicesProvider>(context);
    final inv = invProvider.selectedInvoice ?? invProvider.filteredInvoices.first;

    return AdminScaffold(
      currentRoute: AdminRouteNames.invoicePreview,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AdminPageHeader(
            title: 'Tax Invoice Preview: ${inv.invoiceNumber}',
            subtitle: 'Formal GST billing document issued to ${inv.businessName}',
            breadcrumbs: [
              const BreadcrumbItem(label: 'Home', route: AdminRouteNames.dashboard),
              const BreadcrumbItem(label: 'Invoices', route: AdminRouteNames.invoices),
              BreadcrumbItem(label: inv.invoiceNumber),
            ],
            actions: [
              OutlinedButton.icon(
                onPressed: () {
                  DemoNotificationService.showSuccess(
                    context,
                    'Demo PDF document "${inv.invoiceNumber}.pdf" generated and ready for print dispatch.',
                  );
                },
                icon: const Icon(Icons.download_rounded, size: 16),
                label: const Text('Download PDF'),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  DemoNotificationService.showInfo(
                    context,
                    'Browser print dialog initiated for invoice ${inv.invoiceNumber}.',
                  );
                },
                icon: const Icon(Icons.print, size: 16),
                label: const Text('Print Receipt'),
              ),
            ],
          ),

          // Printable Invoice Container Card
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Card(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: const BorderSide(color: AdminColors.border),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header Row
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AdminColors.primary,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.local_library_rounded, color: Colors.white, size: 24),
                              ),
                              const SizedBox(width: 12),
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('LIBWORK Systems India', style: AdminTextStyles.h2),
                                  Text('GSTIN: 27AABCS9988P1Z4 • HSN 998313', style: AdminTextStyles.caption),
                                  Text('support@libwork.in • Pune, Maharashtra', style: AdminTextStyles.caption),
                                ],
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('TAX INVOICE', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AdminColors.primary, letterSpacing: 1)),
                              const SizedBox(height: 4),
                              Text(inv.invoiceNumber, style: AdminTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold)),
                              Text('Date: ${DateFormatters.formatDate(inv.issueDate)}', style: AdminTextStyles.caption),
                            ],
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),
                      const Divider(color: AdminColors.border, thickness: 1.5),
                      const SizedBox(height: 20),

                      // Billed To & Payment Details
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('BILLED TO:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AdminColors.textSecondary, letterSpacing: 0.5)),
                                const SizedBox(height: 6),
                                Text(inv.businessName, style: AdminTextStyles.h3),
                                Text('Attn: ${inv.ownerName}', style: AdminTextStyles.bodySmall),
                                Text(inv.ownerAddress, style: AdminTextStyles.caption),
                                if (inv.ownerGstin.isNotEmpty)
                                  Text('GSTIN: ${inv.ownerGstin}', style: AdminTextStyles.caption.copyWith(fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const Text('BILLING PERIOD:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AdminColors.textSecondary, letterSpacing: 0.5)),
                              const SizedBox(height: 4),
                              Text(inv.billingPeriod, style: AdminTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600)),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AdminColors.successLight,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: AdminColors.success.withValues(alpha: 0.5)),
                                ),
                                child: Text(
                                  'PAYMENT STATUS: ${inv.paymentStatus.toUpperCase()}',
                                  style: const TextStyle(fontWeight: FontWeight.w800, color: AdminColors.successDark, fontSize: 11),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      const SizedBox(height: 32),

                      // Line Items Table
                      Table(
                        border: TableBorder(
                          horizontalInside: BorderSide(color: AdminColors.border.withValues(alpha: 0.5)),
                          bottom: const BorderSide(color: AdminColors.border),
                        ),
                        columnWidths: const {
                          0: FlexColumnWidth(4),
                          1: FlexColumnWidth(1),
                          2: FlexColumnWidth(1.5),
                          3: FlexColumnWidth(1.5),
                        },
                        children: [
                          TableRow(
                            decoration: const BoxDecoration(color: AdminColors.surfaceVariant),
                            children: const [
                              Padding(padding: EdgeInsets.all(10), child: Text('DESCRIPTION', style: AdminTextStyles.tableHeader)),
                              Padding(padding: EdgeInsets.all(10), child: Text('QTY', textAlign: TextAlign.center, style: AdminTextStyles.tableHeader)),
                              Padding(padding: EdgeInsets.all(10), child: Text('UNIT RATE', textAlign: TextAlign.right, style: AdminTextStyles.tableHeader)),
                              Padding(padding: EdgeInsets.all(10), child: Text('AMOUNT', textAlign: TextAlign.right, style: AdminTextStyles.tableHeader)),
                            ],
                          ),
                          ...inv.items.map((item) {
                            return TableRow(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Text(item.description, style: AdminTextStyles.bodyMedium),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Text('${item.quantity}', textAlign: TextAlign.center, style: AdminTextStyles.bodySmall),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Text(CurrencyFormatters.formatINR(item.unitPrice), textAlign: TextAlign.right, style: AdminTextStyles.bodySmall),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Text(CurrencyFormatters.formatINR(item.amount), textAlign: TextAlign.right, style: AdminTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600)),
                                ),
                              ],
                            );
                          }),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Totals breakdown
                      Align(
                        alignment: Alignment.centerRight,
                        child: SizedBox(
                          width: 280,
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Subtotal:', style: AdminTextStyles.bodySmall),
                                  Text(CurrencyFormatters.formatINR(inv.subtotal), style: AdminTextStyles.bodySmall),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('IGST / CGST+SGST (18%):', style: AdminTextStyles.caption),
                                  Text(CurrencyFormatters.formatINR(inv.taxAmount), style: AdminTextStyles.caption),
                                ],
                              ),
                              const SizedBox(height: 10),
                              const Divider(color: AdminColors.border),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text('Total Amount:', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                                  Text(
                                    CurrencyFormatters.formatINR(inv.totalAmount),
                                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: AdminColors.primary),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 36),
                      const Divider(color: AdminColors.border),
                      const SizedBox(height: 12),
                      const Center(
                        child: Text(
                          'This is a computer-generated simulated GST invoice for LIBWORK Super Admin operations.',
                          style: TextStyle(fontSize: 10, color: AdminColors.textMuted, fontStyle: FontStyle.italic),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
